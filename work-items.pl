#!/usr/bin/perl
# Copyright 2026 OSTERA
use strict;
use warnings;

# work-items.pl - Keeps the work items ready for the website
#
# It lives in OSTERA-org-Working-Groups/wg-tools, and is not copied into
# each Working Group repository. On a Chair's computer, the Makefile of the
# Working Group repository downloads it, at the version named in
# .github/workflows/work-items.yml, into .wg-tools/<version>/. On GitHub,
# the reusable workflows of wg-tools check it out beside the repository.
# Run it from the root of a Working Group repository, through make (make
# update, make add-draft, and so on), or directly:
#
#   perl .wg-tools/v1/work-items.pl <command> [options]
#
# Commands that change registry.yaml, and ask their questions first:
#
#   init-doc       A new work item, or a new version of one, that is only
#                  Planned: asks for the short name, full name, and version,
#                  and writes the folders and registry.yaml.
#   start-doc      The same, and records the date the baseline text was
#                  accepted, which starts In Development. On an existing
#                  version, it only records that date.
#   add-draft      A new draft of a version: copies its files in, and asks
#                  for its fields, suggesting those of the draft before it.
#   check-pdf      Checks a PDF, with the checks of the Secretariat, and
#                  changes nothing
#   last-call      Opens a Working Group Last Call on a draft, or changes its
#                  dates, withdraws it, or records its outcome.
#   public-review  The same, for a Public Review.
#   approved       Records the draft the Working Group approved, and the date.
#   published      Records the publication date of the version, which is the
#                  date on its cover page.
#
# Each shows what it will write, and changes registry.yaml only when that is
# confirmed. They work on the newest version, unless asked otherwise, and
# ask which work item when there is more than one, or take --id ID.
#
# Commands that do not ask anything:
#
#   update [--force]                deletes clutter such as .DS_Store, writes
#                                   SHA512SUMS in every version folder, and
#                                   checks everything
#   check [--base COMMIT] [--strict]  checks everything, and changes nothing
#   status                          lists where every work item stands
#   build [--base COMMIT]           checks, then prepares 06-Website
#   clean                           deletes what build wrote
#
# Each work item has a folder, 03-Work-Items/<id>/, with its registry.yaml
# and a folder for each version, v<version>/, that holds its drafts. A draft
# can be released in several formats, such as draft-ts-jordan-jcs-02.pdf
# and draft-ts-jordan-jcs-02.docx. A format made of many files, such as
# LaTeX, is a folder named the same way, such as
# draft-ts-jordan-jcs-02.latex/. All of them are found in the version
# folder, so registry.yaml lists each draft once, by its number, and never
# names its files. Every draft MUST have a PDF.
#
# The stage of a version is not written in registry.yaml. It is worked out
# from the dates (see versionStatus): Planned, In Development, Last Call,
# Public Review, Approved, or Published. A Working Group Last Call, a Public
# Review, and the approval are separate events, which can happen in any
# order, or at the same time.
#
# update writes SHA512SUMS. A draft file that was already in SHA512SUMS and
# has changed or been deleted since is an error, because a released draft
# must not change: put the original back, or, if the change is on purpose,
# run it again with --force, which records the change in SHA512SUMS.
#
# check reads every registry.yaml and version folder and reports what is
# wrong. Errors are things that leave the website wrong or incomplete, such
# as a draft with no PDF, or a SHA512SUMS that is missing or out of date.
# Warnings are things that are probably mistakes, such as a draft released
# in the future. Notes are only for information, such as a Public Review
# shorter than 30 days, which is allowed as long as one Public Review of
# the version is at least 30 days before it is published; they never make
# check fail, not even with --strict. With --base and a git commit (such as
# origin/main), it also reports drafts that changed after their Working
# Group Last Call or Public Review was recorded in that commit, and Last
# Calls or Public Reviews that were removed. check exits with 1 if it found
# an error, or with --strict if it found a warning. The other commands
# always exit with 0.
#
# build does what check does, and then prepares 06-Website for Jekyll: for
# each work item it writes 06-Website/_data/work_items/<id>.json (the
# registry, with the stage of each version, the formats and SHA-512 sums of
# each draft, and its keywords sorted), and the same data as
# 06-Website/work-items/<id>/registry.json, which the Secretariat's publish
# tool reads. It copies the drafts and SHA512SUMS to
# 06-Website/work-items/<id>/v<version>/, with a ZIP of each format that is
# a folder, and writes the work item's page,
# 06-Website/work-items/<id>/index.md, and a page for each draft,
# 06-Website/work-items/<id>/v<version>/<draft>/index.md. build always
# exits with 0, so a problem never stops the website. Nothing build writes
# is committed; .gitignore lists those folders.
#
# Inside GitHub Actions, each problem is also written as an annotation, so
# it appears on the workflow run and the pull request.
#
# Only modules that come with Perl are used, so it runs on macOS, Linux,
# Git for Windows, and GitHub's runners without installing anything.
# CPAN::Meta::YAML reads the simple YAML that the registries use. The
# commands that change registry.yaml change only the lines they need, and
# read the file again afterwards to make sure it says what they meant.

use CPAN::Meta::YAML;
use Digest::SHA;
use File::Copy qw(copy);
use File::Find qw(find);
use File::Path qw(make_path remove_tree);
use IO::Compress::Zip qw(zip $ZipError);
use JSON::PP;
use POSIX qw(strftime);
use Time::Local qw(timegm);

# ------------------------------------------------------------------------
# Settings
# ------------------------------------------------------------------------

my $sourceDir = '03-Work-Items';
my $siteDir   = '06-Website';
my $dataDir   = "$siteDir/_data/work_items";
my $pagesDir  = "$siteDir/work-items";
my $sumsFile  = 'SHA512SUMS';

# The document type codes, from registry.yaml at pub.ostera.org.
my %typeCodes = map { $_ => 1 } qw(PD STD TS SUP TN TP TR);

# Working Methods: at least one Working Group Last Call of 14 days and at
# least one Public Review of 30 days, before a version is published.
my %stepDays = (last_call => 14, public_review => 30);
my %stepNames = (last_call => 'Working Group Last Call', public_review => 'Public Review');

# draft-<type code>-[<author's last name>-]<short name>-<draft number>.<format>
my $draftNameRegex = qr/^draft-([a-z]{2,3})-(?:[a-z][a-z0-9]*-)?([a-z][a-z0-9]*)-([0-9]{2,})\.([a-z0-9]+)$/;
my $draftNameRule  = 'draft-<type code>-[<author>-]<short name>-<draft number>.<format>, all in lowercase';

# Files that computers leave behind, which update deletes and the rest of
# the script ignores.
my $clutterRegex = qr/^(?:\.DS_Store|\._.*|Thumbs\.db|desktop\.ini)$/i;

# Placeholder texts, from templates or older versions of this script, which
# check reports until they are filled in or deleted.
my %placeholder = (
    name        => 'Full Name',
    affiliation => 'Affiliation',
    id          => 'Document identifier',
    url         => 'https://',
    citation    => 'The Citation Format from the cover page',
    keyword     => 'Keyword',
    summary     => 'One sentence describing the work item.',
);
my $changesPlaceholder = qr/^What changed since /;

# ------------------------------------------------------------------------
# Command line
# ------------------------------------------------------------------------

my %commands = map { $_ => 1 } qw(update check build clean status init-doc start-doc add-draft last-call public-review approved published check-pdf);
my $command = shift @ARGV // '';
my ($base, $strict, $force, $onlyId, $pdfFile, $stage) = ('', 0, 0, '', '', '');
my @newPdfs;   # the PDFs that add-draft copied in
while (@ARGV) {
    my $arg = shift @ARGV;
    if ($arg eq '--base') {
        $base = shift @ARGV // die "error: --base needs a git commit, such as origin/main\n";
    } elsif ($arg eq '--strict') {
        $strict = 1;
    } elsif ($arg eq '--force') {
        $force = 1;
    } elsif ($arg eq '--file') {
        $pdfFile = shift @ARGV // die "error: --file needs a PDF\n";
    } elsif ($arg eq '--stage') {
        $stage = shift @ARGV // die "error: --stage needs draft or final\n";
    } elsif ($arg eq '--id') {
        $onlyId = shift @ARGV // die "error: --id needs the short name of a work item, such as jcs\n";
    } else {
        die "error: unknown option $arg\n";
    }
}

die "usage: perl work-items.pl update [--force] | check [--base COMMIT] [--strict] | status | build [--base COMMIT] | clean | init-doc | start-doc | add-draft | last-call | public-review | approved | published (the last five take --id ID) | check-pdf --file PDF [--stage draft|final] [--id ID] | check-pdf --base COMMIT\n"
    unless $commands{$command};
die "error: run this from the root of the repository (no $sourceDir folder here)\n"
    unless -d $sourceDir;

if ($command eq 'clean') {
    remove_tree($dataDir, $pagesDir);
    print "deleted $dataDir and $pagesDir\n";
    exit 0;
}

my ($errorCount, $warningCount) = (0, 0);
my %scans;    # $scans{$id}{$version} = the drafts found in that folder
my $today = strftime('%Y-%m-%d', localtime);

if ($command eq 'check-pdf') {
    checkPdf();
    exit 0;
}
if ($command eq 'update') {
    removeClutter();
    updateSums();
} elsif ($command eq 'status') {
    showStatus();
    exit 0;
} elsif ($command eq 'init-doc' || $command eq 'start-doc') {
    initDoc($command eq 'start-doc') or exit 0;
} elsif ($command eq 'add-draft') {
    addDraft() or exit 0;
} elsif ($command ne 'check' && $command ne 'build') {
    editItem($command) or exit 0;
}

my $items = checkAll();
checkHistory($base) if $base ne '';

if ($command eq 'build') {
    build($items);
}

if (@newPdfs) {
    print "\nChecking the PDF. These are only warnings, and the draft is already added.\n";
    runPubcheck('', $_) foreach @newPdfs;
}

printSummary();

# Only check fails: the other commands end by saying what to do, and build
# must never stop the website.
exit 0 if $command ne 'check';
exit 1 if $errorCount > 0 || ($strict && $warningCount > 0);
exit 0;

# ------------------------------------------------------------------------
# Reporting
# ------------------------------------------------------------------------

# problem - Reports one problem in a file, on the screen and, inside GitHub
# Actions, as an annotation. $level is error or warning.
sub problem {
    my ($level, $file, $message) = @_;
    $level eq 'error' ? $errorCount++ : $warningCount++;
    print "$level: $file: $message\n";
    if (($ENV{GITHUB_ACTIONS} // '') eq 'true') {
        (my $text = $message) =~ s/%/%25/g;
        print "::${level} file=${file}::${text}\n";
    }
}

sub error   { problem('error', @_) }
sub warning { problem('warning', @_) }

# note - Reports something only for information. It is not counted as a
# problem, so it never makes check fail.
sub note {
    my ($file, $message) = @_;
    print "note: $file: $message\n";
    if (($ENV{GITHUB_ACTIONS} // '') eq 'true') {
        (my $text = $message) =~ s/%/%25/g;
        print "::notice file=${file}::${text}\n";
    }
}

# printSummary - Ends the output with what was found and what to do next.
sub printSummary {
    my @found;
    push @found, "$errorCount error(s)" if $errorCount;
    push @found, "$warningCount warning(s)" if $warningCount;
    my $changes = $command ne 'check' && $command ne 'build';
    if (!@found) {
        print "\nno problems found\n";
        print "Everything is ready to commit: git add -A, then git commit.\n" if $changes;
        return;
    }
    print "\n" . join(' and ', @found) . " found\n";
    return unless $changes || $command eq 'check';
    if ($errorCount) {
        print "Fix the errors, and then run make update again.\n";
    } elsif ($changes) {
        print "Warnings do not stop anything, but please read them. Then commit: git add -A, then git commit.\n";
    }
}

# ------------------------------------------------------------------------
# Reading
# ------------------------------------------------------------------------

# readFile - Returns the whole of a file as text.
sub readFile {
    my ($path) = @_;
    open(my $fh, '<:raw', $path) or die "error: cannot read $path: $!\n";
    my $text = do { local $/; <$fh> };
    close($fh);
    return $text;
}

# readRegistry - Reads one registry.yaml and returns its data, or undef if
# it cannot be read. Problems are reported against $label, unless $quiet.
sub readRegistry {
    my ($label, $text, $quiet) = @_;
    # Some editors, such as Notepad, start the file with a byte order mark.
    $text =~ s/^\xEF\xBB\xBF//;
    if ($text =~ /^( *)\t/m) {
        my $line = () = substr($text, 0, $-[0]) =~ /\n/g;
        error($label, 'line ' . ($line + 1) . ' is indented with a tab; YAML needs spaces') unless $quiet;
        return undef;
    }
    my $yaml = eval { CPAN::Meta::YAML->read_string($text) };
    if (!$yaml) {
        my $reason = $@ || 'unknown error';
        $reason =~ s/\s+at \S+ line \d+.*//s;
        error($label, "cannot be read as YAML: $reason") unless $quiet;
        return undef;
    }
    my $item = $yaml->[0];
    if (ref $item ne 'HASH') {
        error($label, 'must be a list of fields, such as name: and versions:') unless $quiet;
        return undef;
    }
    return $item;
}

# dateDays - Returns the day number of a yyyy-mm-dd date, or undef if it is
# not a real date.
sub dateDays {
    my ($date) = @_;
    return undef unless defined $date && $date =~ /^(\d{4})-(\d{2})-(\d{2})$/;
    my $time = eval { timegm(0, 0, 0, $3, $2 - 1, $1) };
    return defined $time ? int($time / 86400) : undef;
}

sub isEmpty {
    my ($value) = @_;
    return !defined $value || (!ref $value && $value eq '');
}

# listDir - Returns the names in a folder, sorted, without hidden files and
# clutter.
sub listDir {
    my ($dir) = @_;
    opendir(my $dh, $dir) or return ();
    my @names = sort grep { !/^\./ && !/$clutterRegex/ } readdir($dh);
    closedir($dh);
    return @names;
}

# versionDirs - Returns the versions that have a folder in a work item's
# folder, such as 1.0 for v1.0/, oldest first.
sub versionDirs {
    my ($folder) = @_;
    my @versions = map { /^v(.+)$/ ? $1 : () } grep { -d "$folder/$_" } listDir($folder);
    return sort { versionCompare($a, $b) } @versions;
}

sub versionCompare {
    my ($first, $second) = @_;
    my @x = split /\./, $first;
    my @y = split /\./, $second;
    for my $i (0 .. 2) {
        my $c = (($x[$i] // 0) =~ /^\d+$/ ? $x[$i] // 0 : 0) <=> (($y[$i] // 0) =~ /^\d+$/ ? $y[$i] // 0 : 0);
        return $c if $c;
    }
    return 0;
}

# scanVersion - Finds the drafts in one version folder. Returns a hash of
# draft number => { files => [formats, PDF first], stems => {name without
# format => 1}, folders => {format => [the files in it]}, pdf => 1 }, and a
# list of the other files and folders, which do not follow the naming rule.
# A format is a file, or a folder for a format made of many files, such as
# LaTeX. README.md and SHA512SUMS are neither.
sub scanVersion {
    my ($versionDir) = @_;
    my (%drafts, @others);
    foreach my $name (listDir($versionDir)) {
        next if $name eq 'README.md' || $name eq $sumsFile;
        my $isFolder = -d "$versionDir/$name";
        if ($name =~ $draftNameRegex) {
            my $n = $3;
            push @{$drafts{$n}{files}}, $name;
            (my $stem = $name) =~ s/\.[^.]+$//;
            $drafts{$n}{stems}{$stem} = 1;
            if ($isFolder) {
                $drafts{$n}{folders}{$name} = [map { "$name/$_" } folderFiles("$versionDir/$name")];
            } elsif ($name =~ /\.pdf$/) {
                $drafts{$n}{pdf} = 1;
            }
        } else {
            push @others, $isFolder ? "$name/" : $name;
        }
    }
    foreach my $draft (values %drafts) {
        $draft->{files} = [sort { ($b =~ /\.pdf$/) <=> ($a =~ /\.pdf$/) || $a cmp $b } @{$draft->{files}}];
    }
    return (\%drafts, \@others);
}

# folderFiles - Returns the files in a folder and its subfolders, as paths
# relative to it, sorted, without hidden files and clutter.
sub folderFiles {
    my ($dir) = @_;
    my @files;
    find({ no_chdir => 1, wanted => sub {
        my $path = $File::Find::name;
        my $name = (split m{/}, $path)[-1];
        if ($path ne $dir && ($name =~ /^\./ || $name =~ $clutterRegex)) {
            $File::Find::prune = 1;
            return;
        }
        push @files, substr($path, length($dir) + 1) if -f $path;
    } }, $dir);
    return sort @files;
}

# draftPaths - Returns every file of the drafts that scanVersion found, as
# paths relative to the version folder, including the files in folders.
sub draftPaths {
    my ($drafts) = @_;
    my @paths;
    foreach my $draft (values %$drafts) {
        foreach my $name (@{$draft->{files}}) {
            push @paths, $draft->{folders}{$name} ? @{$draft->{folders}{$name}} : $name;
        }
    }
    return sort @paths;
}

# readSums - Reads a SHA512SUMS file and returns a hash of file name =>
# sum, or undef if there is no SHA512SUMS.
sub readSums {
    my ($dir) = @_;
    my $path = "$dir/$sumsFile";
    return undef unless -f $path;
    my %sums;
    foreach my $line (split /\r?\n/, readFile($path)) {
        next if $line =~ /^\s*$/;
        if ($line =~ /^([0-9a-f]{128}) [ *](.+)$/) {
            $sums{$2} = $1;
        } else {
            error($path, "this line is not a SHA-512 sum and a file name: $line");
        }
    }
    return \%sums;
}

sub fileSum {
    my ($path) = @_;
    return Digest::SHA->new(512)->addfile($path, 'b')->hexdigest;
}

# ------------------------------------------------------------------------
# update
# ------------------------------------------------------------------------

# removeClutter - Deletes the files that computers leave behind in
# 03-Work-Items, such as .DS_Store.
sub removeClutter {
    my @clutter;
    find({ no_chdir => 1, wanted => sub {
        my $name = (split m{/}, $File::Find::name)[-1];
        push @clutter, $File::Find::name if -f $File::Find::name && $name =~ $clutterRegex;
    } }, $sourceDir);
    foreach my $path (sort @clutter) {
        unlink($path) ? print "deleted $path\n" : warn "warning: cannot delete $path: $!\n";
    }
}

# updateSums - Writes SHA512SUMS in every version folder. A file that was
# already in SHA512SUMS and has changed or gone keeps its line, unless
# --force, because a released draft must not change.
sub updateSums {
    foreach my $id (listDir($sourceDir)) {
        my $folder = "$sourceDir/$id";
        next unless -d $folder;
        foreach my $v (versionDirs($folder)) {
            my $versionDir = "$folder/v$v";
            my ($drafts) = scanVersion($versionDir);
            my $old = readSums($versionDir) // {};
            my %new;
            foreach my $name (draftPaths($drafts)) {
                $new{$name} = fileSum("$versionDir/$name");
            }
            foreach my $name (sort keys %$old) {
                next if exists $new{$name} && $new{$name} eq $old->{$name};
                # The check that follows reports it.
                if ($force) {
                    print "$versionDir/$name " . (exists $new{$name} ? "has changed; --force replaces its line in $sumsFile" : "has been deleted; --force removes its line from $sumsFile") . "\n";
                    next;
                }
                $new{$name} = $old->{$name};
            }
            my $text = join('', map { "$new{$_}  $_\n" } sort keys %new);
            my $path = "$versionDir/$sumsFile";
            my $current = -f $path ? readFile($path) : undef;
            if ($text eq '') {
                if (defined $current) {
                    unlink($path) or die "error: cannot delete $path: $!\n";
                    print "deleted $path, because the folder has no drafts\n";
                }
                next;
            }
            next if defined $current && $current eq $text;
            open(my $out, '>:raw', $path) or die "error: cannot write $path: $!\n";
            print $out $text;
            close($out) or die "error: cannot write $path: $!\n";
            print "wrote $path (" . scalar(keys %new) . " file(s))\n";
        }
    }
}

# draftLines - The lines of one draft for registry.yaml, from %$d: released,
# changes, authors, editors, supplement_to, updates, obsoletes, citation,
# and keywords. Fields that are empty are left out.
sub draftLines {
    my ($n, $d) = @_;
    my $text = sprintf("      - draft: \"%02d\"\n        released: %s\n", $n, $d->{released});
    $text .= '        changes: ' . yamlString($d->{changes}) . "\n" unless isEmpty($d->{changes});
    foreach my $field (qw(authors editors)) {
        next unless @{$d->{$field} // []};
        $text .= "        $field:\n";
        $text .= '          - name: ' . yamlString($_->{name}) . "\n            affiliation: " . yamlString($_->{affiliation}) . "\n" foreach @{$d->{$field}};
    }
    my $ref = sub {
        my ($r, $first) = @_;
        my $t = '          ' . $first . 'id: ' . yamlString($r->{id}) . "\n";
        $t .= '          ' . (' ' x length $first) . 'url: ' . yamlString($r->{url}) . "\n" unless isEmpty($r->{url});
        return $t;
    };
    $text .= "        supplement_to:\n" . $ref->($d->{supplement_to}, '') if ref $d->{supplement_to} eq 'HASH';
    foreach my $field (qw(updates obsoletes)) {
        next unless @{$d->{$field} // []};
        $text .= "        $field:\n" . join('', map { $ref->($_, '- ') } @{$d->{$field}});
    }
    if (!isEmpty($d->{citation})) {
        my $c = $d->{citation};
        # A citation contains double quotes, so it is in single quotes, as
        # the README shows, unless it also contains a single quote.
        $text .= '        citation: ' . ($c =~ /"/ && $c !~ /'/ ? "'$c'" : yamlString($c)) . "\n";
    }
    if (@{$d->{keywords} // []}) {
        $text .= "        keywords:\n" . join('', map { '          - ' . yamlString($_) . "\n" } @{$d->{keywords}});
    }
    return $text;
}

# versionLines - The lines of a new version with no draft yet.
sub versionLines {
    my ($v, $started) = @_;
    return "  - version: \"$v\"\n    started:" . (isEmpty($started) ? '' : " $started")
        . "\n    approved:\n    published:\n    drafts: []\n";
}

# ------------------------------------------------------------------------
# Changing registry.yaml
# ------------------------------------------------------------------------
#
# registry.yaml is changed line by line, so everything else in it, such as
# comments, stays as it is. The functions below find a version by its
# "  - version:" line and a draft by its "      - draft:" line, with the
# indenting that update writes. If the file is laid out differently, or the
# result does not read back as intended, nothing is changed, and the text
# is printed to add by hand.

sub writeFile {
    my ($path, $text) = @_;
    open(my $out, '>:raw', $path) or die "error: cannot write $path: $!\n";
    print $out $text;
    close($out) or die "error: cannot write $path: $!\n";
}

# editRegistry - Changes registry.yaml with $change, a function from the
# old text to the new text (or undef if it cannot find its place), and
# keeps the change only if $verify accepts the new data. Otherwise it
# prints $manual, the text to add by hand. Returns true if it changed it.
sub editRegistry {
    my ($path, $what, $change, $verify, $manual) = @_;
    my $old = readFile($path);
    (my $plain = $old) =~ s/^\xEF\xBB\xBF//;
    $plain =~ s/\r\n/\n/g;
    my $new = $change->($plain);
    my $item = defined $new ? readRegistry($path, $new, 1) : undef;
    if ($item && $verify->($item)) {
        # Keep the line endings and byte order mark the file had.
        $new =~ s/\n/\r\n/g if $old =~ /\r\n/;
        $new = "\xEF\xBB\xBF$new" if $old =~ /^\xEF\xBB\xBF/;
        writeFile($path, $new);
        print "$path: $what\n";
        return 1;
    }
    print "\n$path is not laid out the way make expects, so it was not changed.\nTo $what, add this by hand:\n\n$manual\n";
    return 0;
}

# versionBlock - The first and last line numbers of a version in @$lines,
# or nothing if it is not there.
sub versionBlock {
    my ($lines, $v) = @_;
    my $start;
    for my $i (0 .. $#$lines) {
        if (!defined $start) {
            $start = $i if $lines->[$i] =~ /^  - version:\s*(["']?)\Q$v\E\1\s*(#.*)?$/;
            next;
        }
        return ($start, lastContent($lines, $start, $i - 1)) if $lines->[$i] =~ /^  - |^[^\s#]/;
    }
    return defined $start ? ($start, lastContent($lines, $start, $#$lines)) : ();
}

# draftBlock - The first and last line numbers of a draft of a version.
sub draftBlock {
    my ($lines, $v, $n) = @_;
    my ($vs, $ve) = versionBlock($lines, $v) or return ();
    my $start;
    for my $i ($vs + 1 .. $ve) {
        if (!defined $start) {
            $start = $i if $lines->[$i] =~ /^      - draft:\s*(["']?)\Q$n\E\1\s*(#.*)?$/;
            next;
        }
        return ($start, lastContent($lines, $start, $i - 1)) if $lines->[$i] =~ /^ {0,6}\S/;
    }
    return defined $start ? ($start, lastContent($lines, $start, $ve)) : ();
}

# lastContent - The last line from $from to $to that is not blank.
sub lastContent {
    my ($lines, $from, $to) = @_;
    $to-- while $to > $from && $lines->[$to] =~ /^\s*$/;
    return $to;
}

sub splitLines { my @l = split /\n/, $_[0], -1; pop @l if @l && $l[-1] eq ''; return \@l }
sub joinLines  { return join('', map { "$_\n" } @{$_[0]}) }

# insertDrafts - Adds the lines of new drafts at the end of a version's
# drafts, replacing "drafts: []" if the version has none yet.
sub insertDrafts {
    my ($text, $v, $draftLines) = @_;
    my $lines = splitLines($text);
    my ($vs, $ve) = versionBlock($lines, $v) or return undef;
    my @new = @{splitLines($draftLines)};
    for my $i ($vs + 1 .. $ve) {
        if ($lines->[$i] =~ /^    drafts:\s*\[\]\s*(#.*)?$/) {
            splice(@$lines, $i, 1, '    drafts:', @new);
            return joinLines($lines);
        }
    }
    splice(@$lines, $ve + 1, 0, @new);
    return joinLines($lines);
}

# appendVersion - Adds a version at the end of the versions.
sub appendVersion {
    my ($text, $block) = @_;
    $text =~ s/\s*\z/\n/;
    return $text . $block;
}

# setVersionField - Sets a field of a version, such as published:, adding
# it just after the version line if it is not there. $value is either one
# value, or a list of pairs of names and values for a field with fields of
# its own, such as approved: with draft: and date:.
sub setVersionField {
    my ($text, $v, $field, $value) = @_;
    my $lines = splitLines($text);
    my ($vs, $ve) = versionBlock($lines, $v) or return undef;
    my @new = ref $value ? ("    $field:", map { "      $_->[0]: $_->[1]" } @$value) : ("    $field: $value");
    for my $i ($vs + 1 .. $ve) {
        next unless $lines->[$i] =~ /^    \Q$field\E:/;
        my $end = $i;
        $end++ while $end + 1 <= $ve && $lines->[$end + 1] =~ /^( {6,}\S|\s*$)/;
        $end = lastContent($lines, $i, $end);
        splice(@$lines, $i, $end - $i + 1, @new);
        return joinLines($lines);
    }
    # Keep the order version, started, approved, published, drafts.
    my $at = $vs + 1;
    my %before = (started => [], approved => ['started'], published => ['started', 'approved']);
    for my $i ($vs + 1 .. $ve) {
        last if $lines->[$i] =~ /^    drafts:/;
        $at = $i + 1 if grep { $lines->[$i] =~ /^    \Q$_\E:/ } @{$before{$field} // []};
        $at = $i + 1 if $lines->[$i] =~ /^ {6,}\S/ && $at == $i;
    }
    splice(@$lines, $at, 0, @new);
    return joinLines($lines);
}

# setItemField - Sets a top level field, such as type: or summary:, adding
# it just before versions: if it is not there.
sub setItemField {
    my ($text, $field, $value) = @_;
    my $lines = splitLines($text);
    for my $i (0 .. $#$lines) {
        if ($lines->[$i] =~ /^\Q$field\E:/) {
            $lines->[$i] = "$field: $value";
            return joinLines($lines);
        }
    }
    for my $i (0 .. $#$lines) {
        next unless $lines->[$i] =~ /^versions:/;
        my $at = $i;
        $at-- while $at > 0 && $lines->[$at - 1] =~ /^\s*$/;
        splice(@$lines, $at, 0, "$field: $value");
        return joinLines($lines);
    }
    return undef;
}

# setDraftStep - Replaces a draft's last_call: or public_review: with the
# fields in @$fields (pairs of name and value), adding it at the end of the
# draft if it is not there.
sub setDraftStep {
    my ($text, $v, $n, $step, $fields) = @_;
    my $lines = splitLines($text);
    my ($ds, $de) = draftBlock($lines, $v, $n) or return undef;
    my @new = ("        $step:", map { "          $_->[0]: $_->[1]" } @$fields);
    for my $i ($ds + 1 .. $de) {
        next unless $lines->[$i] =~ /^        \Q$step\E:\s*(#.*)?$/;
        my $end = $i;
        $end++ while $end + 1 <= $de && $lines->[$end + 1] =~ /^( {10,}\S|\s*$)/;
        $end = lastContent($lines, $i, $end);
        splice(@$lines, $i, $end - $i + 1, @new);
        return joinLines($lines);
    }
    splice(@$lines, $de + 1, 0, @new);
    return joinLines($lines);
}

sub yamlString {
    my ($value) = @_;
    ($value = $value // '') =~ s/(["\\])/\\$1/g;
    return "\"$value\"";
}

# ------------------------------------------------------------------------
# check
# ------------------------------------------------------------------------

# checkAll - Checks every work item folder and returns the work items that
# could be read, as a list of [id, folder, data].
sub checkAll {
    my @items;
    foreach my $id (listDir($sourceDir)) {
        my $folder = "$sourceDir/$id";
        next unless -d $folder;
        if ($id !~ /^[a-z][a-z0-9]*$/) {
            error($folder, 'the folder name must be the short name: lowercase letters and digits, starting with a letter');
        }
        foreach my $v (versionDirs($folder)) {
            my ($drafts, $others) = scanVersion("$folder/v$v");
            $scans{$id}{$v} = $drafts;
            foreach my $n (sort keys %$drafts) {
                my $draft = $drafts->{$n};
                foreach my $name (sort keys %{$draft->{folders} // {}}) {
                    error("$folder/v$v/$name", 'is an empty folder') unless @{$draft->{folders}{$name}};
                }
                next if $draft->{pdf};
                error("$folder/v$v", "draft $n has no PDF; every draft must have a PDF file, beside any other formats (found " . join(', ', @{$draft->{files}}) . ')');
            }
            my @numbers = map { $_ + 0 } sort keys %$drafts;
            for my $i (0 .. $#numbers) {
                next if $numbers[$i] == $i + 1;
                error("$folder/v$v", sprintf('draft %02d is missing; draft numbers start at 01 and increase by one, and the next draft here is %02d', $i + 1, $numbers[$i]));
                last;
            }
            foreach my $name (@$others) {
                error("$folder/v$v/$name", "does not follow the naming rule $draftNameRule (a format made of many files is a folder named the same way, such as draft-ts-jordan-jcs-02.latex), so it is not on the website");
            }
        }
        my $registry = "$folder/registry.yaml";
        if (!-f $registry) {
            error($folder, 'has no registry.yaml, so it is not on the website; run make init-doc or make start-doc to write one');
            next;
        }
        my $text = readFile($registry);
        my $item = readRegistry($registry, $text);
        next unless $item;
        checkItem($id, $folder, $registry, $text, $item);
        push @items, [$id, $folder, $item];
    }
    return \@items;
}

# checkItem - Checks the fields of one work item and each of its versions.
sub checkItem {
    my ($id, $folder, $file, $text, $item) = @_;

    # A Planned work item needs only its name. Once it has a draft, it also
    # needs its type and summary.
    my $anyDraft = grep { ref $_ eq 'HASH' && ref $_->{drafts} eq 'ARRAY' && @{$_->{drafts}} } @{ref $item->{versions} eq 'ARRAY' ? $item->{versions} : []};
    error($file, 'name is missing or empty') if isEmpty($item->{name});
    foreach my $field ($anyDraft ? qw(type summary) : ()) {
        error($file, "$field is missing or empty; it is needed once the work item has a draft (make add-draft asks for it)") if isEmpty($item->{$field});
    }
    if (exists $item->{status}) {
        warning($file, 'status is no longer used, because it is worked out from the dates; delete this line');
    }
    if (($item->{name} // '') =~ /^\Q$placeholder{name}\E \(/) {
        error($file, 'fill in name, the full name of the work item, with its short name in parentheses');
    }
    if (($item->{summary} // '') eq $placeholder{summary}) {
        error($file, 'fill in summary, one sentence describing the work item');
    }
    my $type = $item->{type} // '';
    if ($type ne '' && !$typeCodes{$type}) {
        error($file, "type $type is not a document type code; use one of: " . join(', ', sort keys %typeCodes));
    }
    my $number = $item->{number} // '';
    if ($number ne '') {
        if ($number !~ /^OSTERA ([A-Z]{2,3}) (\d{4,})$/) {
            error($file, "number \"$number\" must look like \"OSTERA TS 1000\", or be left empty until the Secretariat assigns one");
        } elsif ($type ne '' && $1 ne $type) {
            error($file, "number $number does not match type $type");
        }
    }

    # Numbers that are not in double quotes are read as numbers, so "1.10"
    # would become 1.1 and "01" would become 1.
    foreach my $line (split /\n/, $text) {
        if ($line =~ /^\s*-?\s*version:\s*([0-9][0-9.]*)\s*(#.*)?$/) {
            error($file, "version $1 must be in double quotes, as \"$1\"");
        }
        if ($line =~ /^\s*-?\s*draft:\s*([0-9]+)\s*(#.*)?$/) {
            error($file, "draft $1 must be in double quotes, as \"$1\"");
        }
    }

    my $versions = $item->{versions};
    if (ref $versions ne 'ARRAY' || !@$versions) {
        error($file, 'versions must list at least one version');
        return;
    }

    my (%seen, $previousVersion);
    foreach my $version (@$versions) {
        if (ref $version ne 'HASH') {
            error($file, 'each entry under versions must have version: and drafts:');
            next;
        }
        my $v = $version->{version} // '';
        if ($v !~ /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?$/) {
            error($file, "version \"$v\" must be two or three numbers separated by dots, such as \"1.0\"");
            next;
        }
        error($file, "version $v is listed more than once") if $seen{$v}++;
        if (defined $previousVersion && versionCompare($v, $previousVersion) < 0) {
            error($file, "version $v is listed after version $previousVersion; versions must be oldest first");
        }
        $previousVersion = $v;
        checkVersion($id, $folder, $file, $type, $version);
    }

    # Version folders that registry.yaml does not list.
    foreach my $v (versionDirs($folder)) {
        next if $seen{$v} || !%{$scans{$id}{$v} // {}};
        error("$folder/v$v", "version $v is not in registry.yaml, so it is not on the website; run make add-draft to add it");
    }
}

# checkVersion - Checks one version: its approval and publication dates,
# its drafts and their files, SHA512SUMS, and its Last Calls and Public
# Reviews.
sub checkVersion {
    my ($id, $folder, $file, $type, $version) = @_;
    my $v = $version->{version};
    my $label = "version $v";
    my $versionDir = "$folder/v$v";
    my $found = $scans{$id}{$v} // {};

    # started, approved (with the draft it approved), and published.
    my %date;
    my $approval = $version->{approved};
    if (!isEmpty($approval) && ref $approval ne 'HASH') {
        error($file, "$label: approved must have draft: and date:, such as draft: \"02\" and date: 2026-12-01 (make approved writes it)");
        $approval = undef;
    }
    $approval = undef if ref $approval eq 'HASH' && isEmpty($approval->{draft}) && isEmpty($approval->{date});
    my %values = (started => $version->{started}, published => $version->{published}, approved => ($approval ? $approval->{date} : undef));
    foreach my $field (qw(started approved published)) {
        my $value = $values{$field};
        if ($field eq 'approved' && $approval && isEmpty($value)) {
            error($file, "$label: approved needs date:");
        }
        next if isEmpty($value);
        $date{$field} = dateDays($value);
        if (!defined $date{$field}) {
            error($file, "$label: $field \"$value\" must be a date in yyyy-mm-dd form");
        } elsif ($date{$field} > int(time / 86400) + 1) {
            warning($file, "$label: $field $value is in the future");
        }
    }
    my $published = $version->{published};

    my $drafts = $version->{drafts} // [];
    if (ref $drafts ne 'ARRAY') {
        error($file, "$label: drafts must be a list, or [] when no draft has been released");
        return;
    }

    my (%listed, $expected, $previousReleased, $fullLastCall, $fullReview, @short);
    $expected = 1;
    foreach my $draft (@$drafts) {
        if (ref $draft ne 'HASH') {
            error($file, "$label: each entry under drafts must have draft: and released:");
            next;
        }
        my $n = $draft->{draft} // '';
        my $dlabel = "$label, draft $n";
        if ($n !~ /^[0-9]{2,}$/) {
            error($file, "$label: draft \"$n\" must be the draft number with two digits, such as \"01\"");
        } elsif ($n + 0 != $expected) {
            error($file, "$dlabel: expected draft " . sprintf('%02d', $expected) . "; draft numbers start at 01 and increase by one");
        }
        $expected = ($n =~ /^[0-9]+$/ ? $n + 1 : $expected + 1);
        $listed{$n} = 1;

        if (exists $draft->{file}) {
            warning($file, "$dlabel: file: is no longer used, because every format of a draft is found in $versionDir/; delete this line");
        }
        checkDraftFiles($id, $file, $type, $dlabel, $versionDir, $found->{$n});
        checkCover($file, $type, $dlabel, $draft);

        my $released = $draft->{released};
        if (isEmpty($released)) {
            error($file, "$dlabel: released is missing");
        } else {
            my $days = dateDays($released);
            if (!defined $days) {
                error($file, "$dlabel: released \"$released\" must be a date in yyyy-mm-dd form");
            } else {
                warning($file, "$dlabel: released $released is before the previous draft was released")
                    if defined $previousReleased && $days < $previousReleased;
                warning($file, "$dlabel: released $released is in the future")
                    if $days > int(time / 86400) + 1;
                $previousReleased = $days;
            }
        }

        foreach my $step (qw(last_call public_review)) {
            next unless exists $draft->{$step};
            my $length = checkStep($file, "$dlabel, $stepNames{$step}", $draft->{$step}, $step);
            my $opens = ref $draft->{$step} eq 'HASH' ? dateDays($draft->{$step}{opens}) : undef;
            my $released = dateDays($draft->{released});
            if (defined $opens && defined $released && $opens < $released) {
                warning($file, "$dlabel, $stepNames{$step}: opens $draft->{$step}{opens}, before the draft was released on $draft->{released}");
            }
            next unless defined $length && isEmpty($draft->{$step}{withdrawn});
            my $needed = $stepDays{$step};
            if ($length >= $needed) {
                $step eq 'last_call' ? ($fullLastCall = 1) : ($fullReview = 1);
            } else {
                push @short, [$step, "$dlabel, $stepNames{$step}", $length, $needed];
            }
        }
    }

    # The Working Methods need at least one Working Group Last Call of 14
    # days and at least one Public Review of 30 days before publication.
    # Shorter ones are allowed before them, so only a published version is
    # checked.
    # A shorter one is only a note, and only while the version has no Last
    # Call or Public Review that is long enough.
    foreach my $s (@short) {
        my ($step, $slabel, $length, $needed) = @$s;
        next if $step eq 'last_call' ? $fullLastCall : $fullReview;
        my $plural = $step eq 'last_call' ? 'Working Group Last Calls' : 'Public Reviews';
        note($file, "$slabel: lasts $length days. That is allowed, but before version $v is published, at least one of its $plural must last at least $needed days (Working Methods).");
    }
    if (!isEmpty($published) && !$fullLastCall) {
        warning($file, "$label is published, but none of its drafts has a recorded Working Group Last Call of at least $stepDays{last_call} days that was not withdrawn (Working Methods)");
    }
    if (!isEmpty($published) && !$fullReview) {
        warning($file, "$label is published, but none of its drafts has a recorded Public Review of at least $stepDays{public_review} days that was not withdrawn (Working Methods)");
    }

    my ($closes, $last) = lastClose($version);
    if (defined $date{published} && defined $closes && $date{published} <= $closes) {
        warning($file, "$label: published $published must be after the $last");
    }

    # The start, approval, and publication, against the drafts.
    my @all = grep { ref $_ eq 'HASH' } @$drafts;
    my $latest = $all[-1];
    my $firstReleased = @all ? dateDays($all[0]{released}) : undef;
    if (@all && isEmpty($version->{started})) {
        warning($file, "$label: started is empty; add the date the baseline text was accepted (make start-doc)");
    }
    if (defined $date{started} && defined $firstReleased && $date{started} > $firstReleased) {
        warning($file, "$label: started $version->{started} is after the first draft was released on $all[0]{released}");
    }
    if ($approval) {
        my $an = $approval->{draft} // '';
        my ($approved) = grep { ($_->{draft} // '') eq $an } @all;
        if (isEmpty($an)) {
            error($file, "$label: approved needs draft:, the number of the draft the Working Group approved, such as \"02\"");
        } elsif (!$approved) {
            error($file, "$label: approved names draft \"$an\", which is not a draft of this version");
        } else {
            my $released = dateDays($approved->{released});
            if (defined $date{approved} && defined $released && $date{approved} < $released) {
                error($file, "$label: approved $approval->{date} is before draft $an was released on $approved->{released}");
            }
            if ($approved != $latest) {
                note($file, "$label: the Working Group approved draft $an, but the latest draft is $latest->{draft}, so the version is not Approved until the latest draft is approved (make approved).");
            }
        }
    }
    if (defined $date{published}) {
        if (!$approval) {
            warning($file, "$label: is published, but approved is empty; add the draft and the date the Working Group approved it (make approved)");
        } elsif (defined $date{approved} && $date{published} < $date{approved}) {
            warning($file, "$label: published $published is before approved $approval->{date}");
        }
    }

    # Drafts in the folder that registry.yaml does not list.
    foreach my $n (map { $_ + 0 } grep { !$listed{$_} } sort keys %$found) {
        error($versionDir, sprintf("draft %02d (%s) is not in registry.yaml, so it is not on the website; run make add-draft to add it", $n, join(', ', @{$found->{sprintf('%02d', $n)}{files}})));
    }

    checkSums($versionDir, $found) if -d $versionDir;
}

# checkDraftFiles - Checks the files of one draft that registry.yaml lists:
# there must be at least one, one of them must be a PDF, and their names
# must match the work item.
sub checkDraftFiles {
    my ($id, $file, $type, $dlabel, $versionDir, $draft) = @_;
    if (!$draft) {
        error($file, "$dlabel: no file of this draft was found in $versionDir/");
        return;
    }
    my @files = @{$draft->{files}};
    my @stems = sort keys %{$draft->{stems}};
    if (@stems > 1) {
        warning($file, "$dlabel: its files should all have the same name, apart from the format: " . join(', ', @files));
    }
    foreach my $name (@files) {
        next unless $name =~ $draftNameRegex;
        my ($code, $short) = ($1, $2);
        error("$versionDir/$name", "has type code $code, but type is $type") if $type ne '' && $code ne lc $type;
        error("$versionDir/$name", "has short name $short, but the folder is $id") if $short ne $id;
    }
}

# checkCover - Checks the fields of a draft that come from its cover page:
# authors and editors (each with a name and an affiliation; a draft needs
# at least one of them), supplement_to, updates,
# and obsoletes (each with an id, and a url if there is one), citation,
# and keywords (up to 6, in any order; the website sorts them).
sub checkCover {
    my ($file, $type, $dlabel, $draft) = @_;
    if (!isEmpty($draft->{changes}) && !ref $draft->{changes} && $draft->{changes} =~ $changesPlaceholder) {
        error($file, "$dlabel: fill in changes, what changed since the draft before it, or delete the line");
    }
    my $people = 0;
    foreach my $field (qw(authors editors)) {
        next if !exists $draft->{$field} || isEmpty($draft->{$field});
        my $list = $draft->{$field};
        my $one = $field eq 'authors' ? 'author' : 'editor';
        if (ref $list ne 'ARRAY') {
            error($file, "$dlabel: $field must list each $one, with name: and affiliation:");
            next;
        }
        foreach my $a (@$list) {
            if (ref $a ne 'HASH' || isEmpty($a->{name}) || isEmpty($a->{affiliation})) {
                error($file, "$dlabel: every $one needs a name: (the full name) and an affiliation:, as on the cover page");
            } elsif ($a->{name} eq $placeholder{name} || $a->{affiliation} eq $placeholder{affiliation}) {
                error($file, "$dlabel: fill in the $one\'s full name and affiliation, as on the cover page, or delete $field if the cover page lists none");
            } else {
                $people++;
            }
        }
    }
    if (!$people && !grep { exists $draft->{$_} && ref $draft->{$_} eq 'ARRAY' && @{$draft->{$_}} } qw(authors editors)) {
        error($file, "$dlabel: list the authors, the editors, or both, with their full names and affiliations, as on the cover page");
    }
    my $checkRef = sub {
        my ($r, $what) = @_;
        if (ref $r ne 'HASH' || isEmpty($r->{id})) {
            error($file, "$dlabel: each entry of $what needs an id:, such as \"RFC 8785\" or \"OSTERA TS 1000\"");
        } elsif ($r->{id} eq $placeholder{id} || ($r->{url} // '') eq $placeholder{url}) {
            error($file, "$dlabel: fill in the id and url in $what, as on the cover page, or delete $what if the cover page has none (url is optional)");
        } elsif (!isEmpty($r->{url}) && $r->{url} !~ m{^https://}) {
            error($file, "$dlabel: the url of $r->{id} in $what must start with https://");
        }
    };
    if (exists $draft->{supplement_to} && !isEmpty($draft->{supplement_to})) {
        if ($type ne '' && $type ne 'SUP') {
            error($file, "$dlabel: supplement_to is only for a Supplement (type SUP); delete it");
        } else {
            $checkRef->($draft->{supplement_to}, 'supplement_to');
        }
    } elsif ($type eq 'SUP') {
        warning($file, "$dlabel: a Supplement needs supplement_to, the document it supplements, as on the cover page");
    }
    foreach my $field (qw(updates obsoletes)) {
        next unless exists $draft->{$field};
        if (ref $draft->{$field} ne 'ARRAY') {
            error($file, "$dlabel: $field must be a list, or [] when there are none") unless isEmpty($draft->{$field});
            next;
        }
        $checkRef->($_, $field) foreach @{$draft->{$field}};
    }

    my $citation = $draft->{citation};
    if (isEmpty($citation)) {
        warning($file, "$dlabel: citation is missing; add the Citation Format from the cover page");
    } elsif (ref $citation) {
        error($file, "$dlabel: citation must be text, the Citation Format from the cover page");
    } elsif ($citation =~ /^\Q$placeholder{citation}\E/) {
        error($file, "$dlabel: fill in the citation, the Citation Format from the cover page");
    }

    my $keywords = $draft->{keywords};
    if (!defined $keywords || (!ref $keywords && $keywords eq '')) {
        warning($file, "$dlabel: keywords is missing; list the Keywords from the cover page");
    } elsif (ref $keywords ne 'ARRAY' || grep { ref $_ || isEmpty($_) } @$keywords) {
        error($file, "$dlabel: keywords must be a list of words, one per line, each starting with - ");
    } elsif (grep { $_ eq $placeholder{keyword} } @$keywords) {
        error($file, "$dlabel: fill in the keywords, the Keywords from the cover page");
    } else {
        warning($file, "$dlabel: the cover page allows up to 6 keywords, and there are " . scalar(@$keywords)) if @$keywords > 6;
    }
}

# checkSums - Checks that SHA512SUMS in a version folder lists every draft
# file, with its right sum, and nothing else.
sub checkSums {
    my ($versionDir, $found) = @_;
    my @files = draftPaths($found);
    my $sums = readSums($versionDir);
    if (!$sums) {
        error($versionDir, "$sumsFile is missing; run make update") if @files;
        return;
    }
    my %onDisk = map { $_ => 1 } @files;
    foreach my $name (@files) {
        my $path = "$versionDir/$name";
        if (!exists $sums->{$name}) {
            error($path, "is not in $sumsFile; run make update");
        } elsif ($sums->{$name} ne fileSum($path)) {
            error($path, "has changed since it was added to $sumsFile. A released draft must not change. Put the original back, or, if the change is on purpose, run make update FORCE=1");
        }
    }
    foreach my $name (sort keys %$sums) {
        next if $onDisk{$name};
        error("$versionDir/$name", "has been deleted since it was added to $sumsFile. A released draft must not change. Put it back, or, if the deletion is on purpose, run make update FORCE=1");
    }
}

# checkStep - Checks one Working Group Last Call or Public Review and
# returns its length in days, both dates included, or undef.
sub checkStep {
    my ($file, $label, $step, $kind) = @_;
    if (ref $step ne 'HASH') {
        error($file, "$label: must have opens: and closes:");
        return undef;
    }
    my $opens  = dateDays($step->{opens});
    my $closes = dateDays($step->{closes});
    error($file, "$label: opens \"" . ($step->{opens} // '') . '" must be a date in yyyy-mm-dd form') unless defined $opens;
    error($file, "$label: closes \"" . ($step->{closes} // '') . '" must be a date in yyyy-mm-dd form') unless defined $closes;
    foreach my $field (qw(withdrawn recorded)) {
        next if isEmpty($step->{$field});
        error($file, "$label: $field \"$step->{$field}\" must be a date in yyyy-mm-dd form") unless defined dateDays($step->{$field});
    }
    # outcome is either a link to the outcome, which must use https://, or a
    # short text, for Working Groups that do not keep their outcomes on GitHub.
    if (!isEmpty($step->{outcome})) {
        if (ref $step->{outcome}) {
            error($file, "$label: outcome must be a link starting with https://, or a short text in double quotes");
        } elsif ($step->{outcome} =~ m{^\s*http://}i) {
            error($file, "$label: the outcome link must start with https://, not http://");
        }
    }
    return undef unless defined $opens && defined $closes;
    if ($closes < $opens) {
        error($file, "$label: closes $step->{closes} is before opens $step->{opens}");
        return undef;
    }
    my $length = $closes - $opens + 1;
    my $withdrawn = dateDays($step->{withdrawn});
    if (defined $withdrawn && ($withdrawn < $opens || $withdrawn > $closes)) {
        warning($file, "$label: withdrawn $step->{withdrawn} is not between opens $step->{opens} and closes $step->{closes}");
    }
    my $recorded = dateDays($step->{recorded});
    if (defined $recorded && $recorded < $opens) {
        warning($file, "$label: recorded is the date it was added after it was held, so it cannot be before opens");
    }
    return $length;
}

# checkHistory - Compares with a git commit: reports draft files that
# changed or were deleted after their Last Call or Public Review was
# recorded there, and Last Calls or Public Reviews that were removed.
sub checkHistory {
    my ($commit) = @_;
    my %changedFile;
    foreach my $line (gitLines('diff', '--name-status', '--no-renames', $commit, '--', $sourceDir)) {
        my ($status, $path) = split /\t/, $line, 2;
        $changedFile{$path} = $status if defined $path;
    }

    foreach my $registry (gitLines('ls-tree', '-r', '--name-only', $commit, '--', $sourceDir)) {
        next unless $registry =~ m{^\Q$sourceDir\E/([^/]+)/registry\.yaml$};
        my $id = $1;
        my $old = readRegistry("$registry (in $commit)", join("\n", gitLines('show', "$commit:$registry")) . "\n");
        next unless $old && ref $old->{versions} eq 'ARRAY';
        my $new = -f $registry ? readRegistry($registry, readFile($registry), 1) : undef;

        foreach my $version (@{$old->{versions}}) {
            next unless ref $version eq 'HASH' && ref $version->{drafts} eq 'ARRAY';
            my $v = $version->{version} // '';
            foreach my $draft (@{$version->{drafts}}) {
                next unless ref $draft eq 'HASH';
                my $n = $draft->{draft} // '';
                my @steps = grep { ref $draft->{$_} eq 'HASH' } qw(last_call public_review);
                next unless @steps;
                foreach my $path (sort keys %changedFile) {
                    next unless $path =~ m{^\Q$sourceDir/$id/v$v\E/([^/]+)(/.+)?$};
                    my $inFolder = defined $2;
                    next unless $1 =~ $draftNameRegex && $3 eq $n;
                    my $when = "after the " . join(' and ', map { $stepNames{$_} } @steps) . " of draft $n " . (@steps > 1 ? 'were' : 'was') . ' recorded';
                    if ($changedFile{$path} eq 'A' && !$inFolder) {
                        warning($path, "is a new format of draft $n, added $when; it must have exactly the same content as the formats that were reviewed");
                    } else {
                        error($path, ($changedFile{$path} eq 'D' ? 'was deleted' : $changedFile{$path} eq 'A' ? 'was added' : 'was changed') . " $when; a released draft must not change, so release a new draft instead");
                    }
                }
                my $newDraft = findDraft($new, $v, $n);
                foreach my $step (@steps) {
                    if (!$newDraft || ref $newDraft->{$step} ne 'HASH') {
                        error($registry, "version $v, draft $n: its $stepNames{$step} was removed; a Last Call or Public Review stays in the record once it is recorded");
                    }
                }
            }
        }
    }
}

sub findDraft {
    my ($item, $v, $n) = @_;
    return undef unless $item && ref $item->{versions} eq 'ARRAY';
    foreach my $version (@{$item->{versions}}) {
        next unless ref $version eq 'HASH' && ($version->{version} // '') eq $v && ref $version->{drafts} eq 'ARRAY';
        foreach my $draft (@{$version->{drafts}}) {
            return $draft if ref $draft eq 'HASH' && ($draft->{draft} // '') eq $n;
        }
    }
    return undef;
}

# gitLines - Runs git and returns its output lines. Stops with an error if
# git fails, for example because the commit does not exist.
sub gitLines {
    my @args = @_;
    open(my $git, '-|', 'git', @args) or die "error: cannot run git: $!\n";
    my @lines = map { chomp; $_ } <$git>;
    close($git) or die "error: git @args failed; is $base a commit in this repository? (try git fetch first)\n";
    return @lines;
}

# ------------------------------------------------------------------------
# build
# ------------------------------------------------------------------------

# build - Prepares 06-Website for Jekyll from the work items that could be
# read.
sub build {
    my ($list) = @_;
    remove_tree($dataDir, $pagesDir);
    make_path($dataDir);
    my $json = JSON::PP->new->canonical->pretty;
    foreach my $entry (@$list) {
        my ($id, $folder, $item) = @$entry;
        my $data = emptyToNull($item);
        my $pageDir = "$pagesDir/$id";
        make_path($pageDir);
        # The status of each version, and of the work item (its newest
        # version), worked out from the dates.
        delete $data->{status};
        foreach my $version (grep { ref $_ eq 'HASH' } @{ref $data->{versions} eq 'ARRAY' ? $data->{versions} : []}) {
            $version->{status} = $data->{status} = versionStatus($version);
        }
        foreach my $version (@{ref $data->{versions} eq 'ARRAY' ? $data->{versions} : []}) {
            next unless ref $version eq 'HASH';
            my $v = $version->{version} // next;
            my $versionDir = "$folder/v$v";
            my $sums = -d $versionDir ? (readSums($versionDir) // {}) : {};
            make_path("$pageDir/v$v") if -d $versionDir;
            if (-f "$versionDir/$sumsFile") {
                copy("$versionDir/$sumsFile", "$pageDir/v$v/$sumsFile") or die "error: cannot copy $versionDir/$sumsFile: $!\n";
                $version->{sums} = $sumsFile;
            }
            next unless ref $version->{drafts} eq 'ARRAY';
            foreach my $draft (@{$version->{drafts}}) {
                next unless ref $draft eq 'HASH';
                delete $draft->{file};
                my $found = $scans{$id}{$v}{$draft->{draft} // ''} or next;
                my @files;
                foreach my $name (@{$found->{files}}) {
                    (my $format = $name) =~ s/^.*\.//;
                    if (my $inside = $found->{folders}{$name}) {
                        # A format made of many files: offer it as a ZIP.
                        zip([map { "$versionDir/$_" } @$inside] => "$pageDir/v$v/$name.zip",
                            FilterName => sub { s{^\Q$versionDir/\E}{} })
                            or die "error: cannot write $pageDir/v$v/$name.zip: $ZipError\n";
                        push @files, { name => $name, format => uc $format, folder => JSON::PP::true, zip => "$name.zip", count => scalar @$inside };
                    } else {
                        copy("$versionDir/$name", "$pageDir/v$v/$name") or die "error: cannot copy $versionDir/$name: $!\n";
                        push @files, { name => $name, format => uc $format, sha512 => $sums->{$name} // fileSum("$versionDir/$name") };
                    }
                }
                ($draft->{name} = $files[0]{name}) =~ s/\.[^.]+$//;
                $draft->{file} = $files[0]{name};
                $draft->{files} = \@files;
                if (ref $draft->{keywords} eq 'ARRAY') {
                    $draft->{keywords} = [sort { lc $a cmp lc $b } grep { !ref $_ } @{$draft->{keywords}}];
                }
                if (defined $draft->{citation} && !ref $draft->{citation}) {
                    $draft->{citation} =~ s/\s+/ /g;
                    $draft->{citation} =~ s/^ | $//g;
                }
                if ($draft->{name} =~ /^draft-[a-z]+-([a-z][a-z0-9]*)-\Q$id\E-[0-9]+$/) {
                    $draft->{author} = ucfirst $1;
                }
                writePage("$pageDir/v$v/$draft->{draft}", {
                    layout => 'work-item-draft', work_item => $id, version => $v, draft => $draft->{draft},
                    title => $draft->{name}, permalink => "/work-items/$id/v$v/$draft->{draft}/",
                });
            }
        }
        # The same data is published beside the work item's page, as
        # registry.json, for the Secretariat's publish tool.
        foreach my $path ("$dataDir/$id.json", "$pageDir/registry.json") {
            open(my $out, '>:raw', $path) or die "error: cannot write $path: $!\n";
            print $out $json->encode($data);
            close($out) or die "error: cannot write $path: $!\n";
        }

        writePage($pageDir, { layout => 'work-item', work_item => $id, title => $item->{name} // $id, permalink => "/work-items/$id/" });
        print "built the pages of $id\n";
    }
}

# versionStatus - The stage of a version on $today, worked out from its
# dates. The Working Group Last Call, the Public Review, and the approval
# are separate events, in any order; only the latest draft counts:
#
#   Published       published has a date
#   Last Call or    a Working Group Last Call or Public Review of the latest
#   Public Review   draft is open (a Public Review first, if both are)
#   Approved        the latest draft is approved, on or before today
#   Last Call or    otherwise, the Last Call or Public Review of the latest
#   Public Review   draft that opened last, if one has opened
#   In Development  started has a date, or the version has a draft
#   Planned         otherwise
sub versionStatus {
    my ($version) = @_;
    return 'Published' unless isEmpty($version->{published});
    my $now = dateDays($today);
    my @drafts = grep { ref $_ eq 'HASH' } @{ref $version->{drafts} eq 'ARRAY' ? $version->{drafts} : []};
    my $latest = $drafts[-1];
    my %name = (last_call => 'Last Call', public_review => 'Public Review');
    if ($latest) {
        my (@open, @reached);
        foreach my $step (qw(public_review last_call)) {
            my $s = $latest->{$step};
            next unless ref $s eq 'HASH';
            my ($o, $c) = (dateDays($s->{opens}), dateDays($s->{closes}));
            next unless defined $o && $o <= $now;
            push @reached, [$o, $name{$step}];
            push @open, $name{$step} if isEmpty($s->{withdrawn}) && defined $c && $now <= $c;
        }
        return $open[0] if @open;
        my $approval = ref $version->{approved} eq 'HASH' ? $version->{approved} : {};
        my $approved = dateDays($approval->{date});
        return 'Approved' if ($approval->{draft} // '') eq ($latest->{draft} // '') && defined $approved && $approved <= $now;
        return (sort { $b->[0] <=> $a->[0] } @reached)[0][1] if @reached;
        return 'In Development';
    }
    return isEmpty($version->{started}) ? 'Planned' : 'In Development';
}

# writePage - Writes a page for Jekyll, index.md in $dir, with only front
# matter. Every value is written in double quotes, so a version such as
# "1.10" or a draft such as "01" stays as it is.
sub writePage {
    my ($dir, $fields) = @_;
    make_path($dir);
    my $text = "---\n";
    foreach my $key (qw(layout work_item version draft title permalink)) {
        next unless defined $fields->{$key};
        (my $value = $fields->{$key}) =~ s/(["\\])/\\$1/g;
        $text .= "$key: \"$value\"\n";
    }
    open(my $out, '>:raw', "$dir/index.md") or die "error: cannot write $dir/index.md: $!\n";
    print $out "$text---\n";
    close($out) or die "error: cannot write $dir/index.md: $!\n";
}

# emptyToNull - Returns a copy of the registry data with every empty value
# as null, so that Liquid treats published: with no date as not published.
sub emptyToNull {
    my ($value) = @_;
    return [map { emptyToNull($_) } @$value] if ref $value eq 'ARRAY';
    return { map { $_ => emptyToNull($value->{$_}) } keys %$value } if ref $value eq 'HASH';
    return isEmpty($value) ? undef : $value;
}

# ------------------------------------------------------------------------
# Asking questions
# ------------------------------------------------------------------------

# ask - Asks a question and returns the answer, or $default if the answer
# is empty or there is no more input.
sub ask {
    my ($question, $default) = @_;
    print $question, (defined $default && $default ne '' ? " [$default]" : ''), ': ';
    my $answer = <STDIN>;
    if (!defined $answer) {
        print "\n";
        return $default // '';
    }
    $answer =~ s/^\s+|\s+$//g;
    return $answer eq '' ? ($default // '') : $answer;
}

# askDate - Asks for a date until it is one, on or after $earliest (a day
# number, explained by $why) if given, and not in the future if $notFuture.
# lastClose - Returns when the last Working Group Last Call or Public Review
# of a version closes, in days, and what it is, or nothing when there is
# none. A withdrawn one does not count.
sub lastClose {
    my ($version) = @_;
    my ($closes, $name);
    foreach my $draft (versionDrafts($version)) {
        foreach my $step (qw(last_call public_review)) {
            my $s = $draft->{$step};
            next unless ref $s eq 'HASH' && isEmpty($s->{withdrawn});
            my $c = dateDays($s->{closes});
            ($closes, $name) = ($c, "$stepNames{$step} of draft $draft->{draft} closes ($s->{closes})") if defined $c && (!defined $closes || $c > $closes);
        }
    }
    return ($closes, $name);
}

sub askDate {
    my ($question, $default, $earliest, $why, $notFuture) = @_;
    while (1) {
        my $date = ask($question, $default);
        my $days = dateDays($date);
        if (!defined $days) {
            print "  Please give a date in yyyy-mm-dd form, such as $today.\n";
        } elsif (defined $earliest && $days < $earliest) {
            print "  It must be on or after $why.\n";
        } elsif ($notFuture && $days > dateDays($today)) {
            print "  It cannot be in the future.\n";
        } else {
            return $date;
        }
    }
}

sub askYes {
    my ($question, $default) = @_;
    while (1) {
        my $answer = ask("$question (y/n)", $default ? 'y' : 'n');
        return 1 if $answer =~ /^y(es)?$/i;
        return 0 if $answer =~ /^no?$/i;
        print "  Please answer y or n.\n";
    }
}

sub dayDate {
    my ($days) = @_;
    return strftime('%Y-%m-%d', gmtime($days * 86400));
}

# askList - Shows the current entries of a list, such as the authors, and
# asks whether to keep them. If not, it asks for each new entry, with the
# questions in @$parts (pairs of a field and a question, the first of
# which ends the list when it is answered empty).
sub askList {
    my ($title, $current, $parts, $show) = @_;
    if (@$current) {
        print "$title:\n";
        print '  ', $show->($_), "\n" foreach @$current;
        return $current if askYes("Keep these $title", 1);
        print "Give the new $title, one at a time.\n";
    } else {
        print "$title: none\n";
        return [] unless askYes("Add $title", 0);
    }
    my @list;
    while (1) {
        my %entry;
        foreach my $part (@$parts) {
            my ($field, $question) = @$part;
            my $answer = ask($question);
            last if $answer eq '' && $field eq $parts->[0][0];
            $entry{$field} = $answer;
        }
        last unless %entry;
        push @list, \%entry;
    }
    return \@list;
}

# pickItem - Picks the work item: the one given with --id (ID= on the make
# command line), the only one, or the one the Chair chooses. Returns its
# id, the path of its registry.yaml, and its data, or nothing.
sub pickItem {
    my @ids = grep { -f "$sourceDir/$_/registry.yaml" } listDir($sourceDir);
    if (!@ids) {
        print "There is no work item yet. Run make init-doc or make start-doc first.\n";
        return;
    }
    my $id = $onlyId;
    if ($id eq '' && @ids == 1) {
        $id = $ids[0];
    } elsif ($id eq '') {
        print "Work items:\n";
        for my $i (0 .. $#ids) {
            my $item = readRegistry("$sourceDir/$ids[$i]/registry.yaml", readFile("$sourceDir/$ids[$i]/registry.yaml"), 1);
            printf "  %d. %s  %s\n", $i + 1, $ids[$i], ($item && !isEmpty($item->{name}) ? $item->{name} : '');
        }
        my $answer = ask('Which work item (number or short name)');
        $id = $answer =~ /^\d+$/ && $answer >= 1 && $answer <= @ids ? $ids[$answer - 1] : $answer;
    }
    my $registry = "$sourceDir/$id/registry.yaml";
    if (!-f $registry) {
        print "There is no work item $id ($registry does not exist).\n";
        return;
    }
    my $item = readRegistry($registry, readFile($registry));
    if (!$item || ref $item->{versions} ne 'ARRAY' || !grep { ref $_ eq 'HASH' } @{$item->{versions}}) {
        print "$registry cannot be read, or has no versions. Fix it, and then run this again.\n";
        return;
    }
    return ($id, $registry, $item);
}

sub itemVersions { return grep { ref $_ eq 'HASH' } @{ref $_[0]{versions} eq 'ARRAY' ? $_[0]{versions} : []} }
sub versionDrafts { return grep { ref $_ eq 'HASH' } @{ref $_[0]{drafts} eq 'ARRAY' ? $_[0]{drafts} : []} }

# pickVersion - Picks a version of a work item, suggesting the newest. With
# $allowNew, a version that is not in registry.yaml yet is allowed, and
# returned with an empty hash.
sub pickVersion {
    my ($item, $allowNew) = @_;
    my @versions = itemVersions($item);
    my $newest = $versions[-1]{version} // '1.0';
    return ($newest, $versions[-1]) if @versions == 1 && !$allowNew;
    while (1) {
        my $v = ask('Version' . (@versions > 1 || $allowNew ? ' (' . join(', ', map { $_->{version} } @versions) . ($allowNew ? ', or a new one' : '') . ')' : ''), $newest);
        $v =~ s/^v//;
        my ($version) = grep { ($_->{version} // '') eq $v } @versions;
        return ($v, $version) if $version;
        if (!$allowNew) {
            print "  There is no version $v.\n";
        } elsif ($v !~ /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?$/) {
            print "  A version is two or three numbers separated by dots, such as 1.0 or 1.1.\n";
        } elsif (versionCompare($v, $newest) <= 0) {
            print "  A new version must be newer than $newest.\n";
        } else {
            return ($v, {});
        }
    }
}

# pickDraft - Picks a draft of a version, suggesting the latest.
sub pickDraft {
    my ($version) = @_;
    my @drafts = versionDrafts($version);
    my $latest = $drafts[-1]{draft} // '';
    while (1) {
        my $n = ask('Draft number', $latest);
        $n = sprintf('%02d', $n) if $n =~ /^\d$/;
        my ($draft) = grep { ($_->{draft} // '') eq $n } @drafts;
        return ($n, $draft) if $draft;
        print "  There is no draft $n. The drafts are " . join(', ', map { $_->{draft} } @drafts) . ".\n";
    }
}

# draftName - The name of a draft, such as draft-ts-jordan-jcs-02, from the
# files in its version folder.
sub draftName {
    my ($id, $v, $n) = @_;
    my ($drafts) = scanVersion("$sourceDir/$id/v$v");
    my $draft = $drafts->{$n} or return "draft $n";
    (my $name = $draft->{files}[0]) =~ s/\.[^.]+$//;
    return $name;
}

# keepDir - Makes a folder that git keeps even while it is empty.
sub keepDir {
    my ($dir) = @_;
    make_path($dir);
    writeFile("$dir/.gitkeep", '') unless glob("$dir/*");
}

# ------------------------------------------------------------------------
# init-doc and start-doc
# ------------------------------------------------------------------------

# initDoc - A new work item, a new version of one, or (with $start) the
# date the baseline text of a version was accepted. Returns true if it
# changed something.
sub initDoc {
    my ($start) = @_;
    my $id = $onlyId;
    while (1) {
        $id = ask('Short name of the work item, lowercase letters and digits, starting with a letter, such as jcs') if $id eq '';
        last if $id =~ /^[a-z][a-z0-9]*$/;
        print "  The short name must be lowercase letters and digits, starting with a letter.\n";
        $id = '';
    }
    my $folder = "$sourceDir/$id";
    my $registry = "$folder/registry.yaml";

    if (!-f $registry) {
        print "\nA new work item, $id.\n";
        my $name = '';
        $name = ask('Full name, with the short name in parentheses, such as JSON Canonicalization Scheme (' . uc($id) . ')') until $name ne '';
        my $v;
        while (1) {
            $v = ask('Version', '1.0');
            $v =~ s/^v//;
            last if $v =~ /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?$/;
            print "  A version is two or three numbers separated by dots, such as 1.0.\n";
        }
        my $started = $start ? askDate('Date the baseline text was accepted', $today, undef, undef, 1) : '';
        my $text = 'name: ' . yamlString($name) . "\nnumber:\ntype:\nsummary:\n\nversions:\n" . versionLines($v, $started);
        print "\nThis will create $folder/v$v/ and $registry:\n\n$text\n";
        return 0 unless askYes('Create it', 1);
        keepDir("$folder/v$v");
        writeFile($registry, $text);
        print "\nwrote $registry\nThe stage is " . ($start ? 'In Development' : 'Planned') . ". When the first draft is ready, run make add-draft.\n";
        return 1;
    }

    my $item = readRegistry($registry, readFile($registry));
    if (!$item || ref $item->{versions} ne 'ARRAY') {
        print "$registry cannot be read. Fix it, and then run this again.\n";
        return 0;
    }
    my @versions = itemVersions($item);
    my $newest = @versions ? $versions[-1]{version} : '';
    print "\n$id is already a work item: " . ($item->{name} // '') . ".\n";
    my $suggest = $start && @versions && isEmpty($versions[-1]{started}) ? $newest
        : $newest =~ /^(\d+)\.(\d+)$/ ? "$1." . ($2 + 1) : '1.0';
    my $v;
    while (1) {
        $v = ask($start ? 'Version that the baseline text is for' : 'New version', $suggest);
        $v =~ s/^v//;
        if ($v !~ /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?$/) {
            print "  A version is two or three numbers separated by dots, such as 1.1.\n";
        } elsif ($start && grep { $_->{version} eq $v } @versions) {
            last;
        } elsif (grep { $_->{version} eq $v } @versions) {
            print "  Version $v is already in $registry.\n";
        } elsif ($newest ne '' && versionCompare($v, $newest) <= 0) {
            print "  A new version must be newer than $newest.\n";
        } else {
            last;
        }
    }
    my ($version) = grep { $_->{version} eq $v } @versions;
    if ($version) {
        print "Version $v was started on $version->{started}.\n" unless isEmpty($version->{started});
        my @drafts = versionDrafts($version);
        my $first = @drafts ? dateDays($drafts[0]{released}) : undef;
        my $started = askDate('Date the baseline text was accepted', isEmpty($version->{started}) ? $today : $version->{started}, undef, undef, 1);
        print "  Note: that is after draft $drafts[0]{draft} was released on $drafts[0]{released}.\n" if defined $first && dateDays($started) > $first;
        print "\nThis will set started: $started for version $v in $registry.\n";
        return 0 unless askYes('Write it', 1);
        return editRegistry($registry, "version $v started on $started", sub { setVersionField($_[0], $v, 'started', $started) },
            sub { my $x = findVersion($_[0], $v); $x && ($x->{started} // '') eq $started }, "    started: $started   (in version $v)");
    }
    my $started = $start ? askDate('Date the baseline text was accepted', $today, undef, undef, 1) : '';
    my $lines = versionLines($v, $started);
    print "\nThis will create $folder/v$v/ and add to $registry:\n\n$lines\n";
    return 0 unless askYes('Write it', 1);
    return 0 unless editRegistry($registry, "added version $v", sub { appendVersion($_[0], $lines) }, sub { findVersion($_[0], $v) }, $lines);
    keepDir("$folder/v$v");
    print "When the first draft of version $v is ready, run make add-draft.\n";
    return 1;
}

# ------------------------------------------------------------------------
# add-draft
# ------------------------------------------------------------------------

# localPath - A path as typed or dropped into a terminal: without quotes
# or the backslashes before spaces, and with ~ for the home folder.
sub localPath {
    my ($path) = @_;
    $path =~ s/^(["'])(.*)\1$/$2/;
    $path =~ s/\\(.)/$1/g unless $^O eq 'MSWin32';
    $path =~ s{^~(?=/|$)}{$ENV{HOME} // $ENV{USERPROFILE} // '~'}e;
    $path =~ s{/+$}{};
    return $path;
}

# copyTree - Copies a file, or a folder with everything in it.
sub copyTree {
    my ($from, $to) = @_;
    if (-f $from) {
        copy($from, $to) or die "error: cannot copy $from to $to: $!\n";
        return;
    }
    make_path($to);
    find({ no_chdir => 1, wanted => sub {
        (my $rel = $File::Find::name) =~ s/^\Q$from\E\/?//;
        return if $rel eq '' || (split m{/}, $rel)[-1] =~ $clutterRegex;
        if (-d $File::Find::name) {
            make_path("$to/$rel");
        } else {
            copy($File::Find::name, "$to/$rel") or die "error: cannot copy $File::Find::name: $!\n";
        }
    } }, $from);
}

# addDraft - Adds a draft: copies its files into the version folder, asks
# for its fields, suggesting those of the draft before it, and adds it to
# registry.yaml. Returns true if it did.
sub addDraft {
    my ($id, $registry, $item) = pickItem() or return 0;
    my ($v, $version) = pickVersion($item, 1);
    my $newVersion = !%$version;
    my @drafts = versionDrafts($version);
    my $n = sprintf('%02d', @drafts + 1);
    my $dir = "$sourceDir/$id/v$v";
    my @allDrafts = map { versionDrafts($_) } itemVersions($item);
    my $previous = $newVersion || !@drafts ? $allDrafts[-1] : $drafts[-1];
    my $type = $item->{type} // '';
    print "\nDraft $n of version $v of $id" . ($newVersion ? ' (a new version)' : '') . ".\n\n";

    # The files: the ones already in the folder, or the ones to copy in.
    my ($found) = -d $dir ? scanVersion($dir) : ({});
    my @files;
    if ($found->{$n}) {
        print "The folder already has draft $n: " . join(', ', @{$found->{$n}{files}}) . ".\n";
        return 0 unless askYes('Use these files', 1);
    } else {
        print "Give the path of each file of the draft (the PDF, and any other formats), such as\n~/Downloads/draft-" . ($type eq '' ? 'ts' : lc $type) . "-jordan-$id-$n.pdf. You can also drop a file into this window. A format made\nof many files, such as LaTeX, is a folder. Give an empty answer when you are done.\n";
        while (1) {
            my $answer = ask('File');
            if ($answer eq '') {
                last if grep { /\.pdf$/ } map { $_->[1] } @files;
                print "  Every draft needs a PDF.\n";
                next;
            }
            my $path = localPath($answer);
            (my $name = $path) =~ s{^.*[/\\]}{};
            if (!-e $path) {
                print "  There is no file $path.\n";
            } elsif ($name !~ $draftNameRegex || $2 ne $id || $3 ne $n) {
                print "  $name must be named draft-<type code>-[<author>-]$id-$n.<format>, all in lowercase.\n";
            } elsif ($type ne '' && uc $1 ne $type) {
                print "  $name has type code $1, but the work item's type is $type.\n";
            } elsif (-e "$dir/$name") {
                print "  $dir/$name already exists.\n";
            } elsif (-d $path ? $name =~ /\.pdf$/ : !-f $path) {
                print "  $name is not a file.\n";
            } else {
                push @files, [$path, $name];
                $type = uc $1 if $type eq '';
            }
        }
    }
    if ($type eq '') {
        my ($name) = $found->{$n} ? @{$found->{$n}{files}} : ();
        $type = uc $1 if defined $name && $name =~ $draftNameRegex;
    }

    # The work item's own fields, if they are not there yet.
    my %itemSet;
    $itemSet{type} = $type if isEmpty($item->{type}) && $type ne '';
    if (isEmpty($item->{summary})) {
        my $summary = '';
        $summary = ask('Summary of the work item, one sentence') until $summary ne '';
        $itemSet{summary} = yamlString($summary);
    }
    if (isEmpty($item->{number})) {
        my $number = ask('Document number, if the Secretariat has given one, such as OSTERA ' . ($type || 'TS') . ' 1000 (or leave it empty)', '');
        $itemSet{number} = yamlString($number) if $number ne '';
    }

    # The draft's fields, suggesting those of the draft before it.
    $previous = {} unless ref $previous eq 'HASH';
    print "\n" . (%$previous ? "The fields of draft $previous->{draft} are suggested. " : '') . "Answer each question, or press Enter to keep the suggestion.\n";
    my %d;
    my $earliest = @drafts ? dateDays($drafts[-1]{released}) : undef;
    $d{released} = askDate('Released', $today, $earliest, (@drafts ? "the release of draft $drafts[-1]{draft} ($drafts[-1]{released})" : ''), 1);
    if (%$previous) {
        $d{changes} = ask('What changed since ' . ($newVersion || !@drafts ? 'the previous version' : "draft $previous->{draft}") . ' (or leave it empty)', '');
    }
    my $people = sub { [map { { name => $_->{name} // '', affiliation => $_->{affiliation} // '' } } grep { ref $_ eq 'HASH' } @{ref $previous->{$_[0]} eq 'ARRAY' ? $previous->{$_[0]} : []}] };
    my $showPerson = sub { "$_[0]{name}, $_[0]{affiliation}" };
    while (1) {
        $d{authors} = askList('Authors', $people->('authors'), [['name', 'Author full name (empty when done)'], ['affiliation', 'Affiliation']], $showPerson);
        $d{editors} = askList('Editors', $people->('editors'), [['name', 'Editor full name (empty when done)'], ['affiliation', 'Affiliation']], $showPerson);
        last if @{$d{authors}} || @{$d{editors}};
        print "  A draft needs at least one author or editor, as on its cover page.\n";
    }
    my $refs = sub { my $r = $previous->{$_[0]}; [map { { id => $_->{id} // '', url => $_->{url} // '' } } grep { ref $_ eq 'HASH' } (ref $r eq 'ARRAY' ? @$r : ref $r eq 'HASH' ? ($r) : ())] };
    my $showRef = sub { $_[0]{id} . (isEmpty($_[0]{url}) ? '' : ", $_[0]{url}") };
    my $refParts = sub { [['id', "$_[0] (the document identifier, such as RFC 8785; empty when done)"], ['url', 'Link, starting with https:// (or leave it empty)']] };
    if ($type eq 'SUP') {
        my $list = askList('Supplement To', $refs->('supplement_to'), $refParts->('Document it supplements'), $showRef);
        $d{supplement_to} = $list->[0];
    }
    $d{updates} = askList('Updates', $refs->('updates'), $refParts->('Document it updates'), $showRef);
    $d{obsoletes} = askList('Obsoletes', $refs->('obsoletes'), $refParts->('Document it obsoletes'), $showRef);
    my $citation = isEmpty($previous->{citation}) || ref $previous->{citation} ? '' : $previous->{citation};
    $citation =~ s/\s+/ /g;
    if ($citation ne '') {
        print "Citation Format:\n  $citation\n";
        $citation = '' unless askYes('Keep it (change it if the date or version changed)', 1);
    }
    $citation = ask('Citation Format, exactly as on the cover page (or leave it empty for now)', '') if $citation eq '';
    $d{citation} = $citation;
    my @keywords = grep { !ref $_ && !isEmpty($_) } @{ref $previous->{keywords} eq 'ARRAY' ? $previous->{keywords} : []};
    if (@keywords) {
        print 'Keywords: ' . join(', ', @keywords) . "\n";
        @keywords = () unless askYes('Keep them', 1);
    }
    if (!@keywords) {
        my $answer = ask('Keywords, as on the cover page, separated by commas, up to 6 (or leave it empty for now)', '');
        @keywords = grep { $_ ne '' } map { s/^\s+|\s+$//gr } split /,/, $answer;
    }
    $d{keywords} = \@keywords;
    $d{supplement_to} = undef unless ref $d{supplement_to} eq 'HASH' && !isEmpty($d{supplement_to}{id});

    # What will be written.
    my $lines = draftLines($n + 0, \%d);
    my $setStarted = isEmpty($version->{started}) ? $today : '';
    print "\n";
    print "This will copy into $dir/:\n" . join('', map { "  $_->[1]\n" } @files) . "\n" if @files;
    print "and add to $registry:\n\n";
    print "$_: $itemSet{$_}\n" foreach sort keys %itemSet;
    print "\n" if %itemSet;
    print $newVersion ? versionLines($v, $setStarted) =~ s/    drafts: \[\]\n/    drafts:\n/r : "  (in version $v)\n" . ($setStarted ne '' ? "    started: $setStarted\n" : '');
    print $lines, "\n";
    return 0 unless askYes('Write it', 1);

    make_path($dir);
    copyTree($_->[0], "$dir/$_->[1]") foreach @files;
    unlink "$dir/.gitkeep";
    my $change = sub {
        my $t = shift;
        foreach my $field (sort keys %itemSet) {
            $t = setItemField($t, $field, $itemSet{$field}) // return undef;
        }
        $t = appendVersion($t, versionLines($v, $setStarted)) if $newVersion;
        $t = setVersionField($t, $v, 'started', $setStarted) // return undef if !$newVersion && $setStarted ne '';
        return insertDrafts($t, $v, $lines);
    };
    my $ok = editRegistry($registry, "added draft $n of version $v", $change, sub { defined findDraft($_[0], $v, $n) }, $lines);
    if (!$ok) {
        print "The files were copied into $dir/. Add the draft to $registry by hand, then run make update.\n";
    } else {
        print "Version $v had no start date, so started is set to today. If the baseline text was accepted on another day, change it with make start-doc.\n"
            if $setStarted ne '';
    }
    updateSums();
    @newPdfs = grep { /\.pdf$/ && -f $_ } map { "$dir/$_->[1]" } @files if $ok;
    return 1;
}

# ------------------------------------------------------------------------
# check-pdf
# ------------------------------------------------------------------------

# The checks of a PDF are not here. They are in pubcheck, the program the
# Secretariat publishes with, so that a chair and the Secretariat always see
# the same result. GitHub builds it for each kind of computer when it
# changes, and this script downloads it. PUBCHECK_URL is for the tests.
my $pubcheckUrl;
my $pubcheckDir;

# checkPdf - check-pdf: checks one PDF, or, with --base, every PDF of a
# draft that changed since that commit. It changes nothing, and what it
# finds never makes the command fail.
sub checkPdf {
    if ($pdfFile ne '') {
        runPubcheck($stage, localPath($pdfFile));
        return;
    }
    die "error: name the PDF, for example: make check-pdf FILE=~/Downloads/draft-ts-jordan-jcs-02.pdf\n" if $base eq '';
    my @list = gitLines('diff', '--name-only', '--diff-filter=AMR', "$base...HEAD", '--', $sourceDir);
    my @pdfs = grep { m{/(draft-[a-z0-9-]+\.pdf)$} && $1 =~ $draftNameRegex && -f $_ } @list;
    print "No PDF of a draft was added or changed.\n" unless @pdfs;
    runPubcheck($stage, $_) foreach @pdfs;
}

# runPubcheck - Checks one PDF with pubcheck, and compares it with the
# registry.yaml here, when this Working Group has the work item.
sub runPubcheck {
    my ($at, $file) = @_;
    if (!-f $file) {
        print "error: there is no file $file\n";
        return;
    }
    my $program = getPubcheck() or return;
    (my $name = $file) =~ s{^.*[/\\]}{};
    my $id = $onlyId;
    $id = $2 if $id eq '' && $name =~ $draftNameRegex;
    $id = lc $1 if $id eq '' && $name =~ /^OSTERA-[A-Z]+-[0-9]+-[0-9]+-([A-Za-z0-9]+)-v/;
    my @options;
    push @options, '-stage', $at if $at ne '';
    push @options, '-id', $id if $id ne '';
    push @options, '-github' if $ENV{GITHUB_ACTIONS};
    my $record = "$pubcheckDir/registry.json";
    my $registry = "$sourceDir/$id/registry.yaml";
    if ($id =~ /^[a-z][a-z0-9]*$/ && -f $registry) {
        my $item = readRegistry($registry, readFile($registry), 1);
        if (ref $item eq 'HASH') {
            open(my $out, '>:raw', $record) or die "error: cannot write $record: $!\n";
            print $out JSON::PP->new->canonical->encode(emptyToNull($item));
            close($out) or die "error: cannot write $record: $!\n";
            push @options, '-record', $record;
            my $config = -f "$siteDir/_config.yml" ? readFile("$siteDir/_config.yml") : '';
            push @options, '-wg', $1 if $config =~ /^short_title:\s*"?([^"\n]+?)"?\s*$/m;
        }
    }
    print "\n";
    $| = 1;
    system($program, 'check-pdf', @options, $file);
    print "warning: the PDF could not be checked\n" if $? != 0;
    unlink $record;
}

# getPubcheck - Returns the path of pubcheck. It is downloaded when it is
# not here, or when there is a newer one, and it is only used when its
# SHA-512 sum is right. Without a network connection, the copy that is here
# is used. Returns nothing, after saying why, when there is none.
my $pubcheckReady;
sub getPubcheck {
    return $pubcheckReady if defined $pubcheckReady;
    $pubcheckUrl = $ENV{PUBCHECK_URL} || 'https://github.com/OSTERA-org/publications/releases/download/pubcheck';
    $pubcheckDir = '.wg-tools/pubcheck';
    $pubcheckReady = '';
    my $system = $^O =~ /^(?:MSWin32|msys|cygwin)$/ ? 'windows' : $^O;
    my $machine = $system eq 'windows' ? 'amd64' : `uname -m`;
    chomp $machine;
    $machine = { x86_64 => 'amd64', aarch64 => 'arm64' }->{$machine} // $machine;
    # An Intel copy of perl on an Apple computer says x86_64, and works too.
    my $name = "pubcheck-$system-$machine" . ($system eq 'windows' ? '.exe' : '');
    my $path = "$pubcheckDir/$name";
    make_path($pubcheckDir);

    my $sums = "$pubcheckDir/SHA512SUMS";
    my $want = '';
    if (download("$pubcheckUrl/SHA512SUMS", "$sums.new")) {
        ($want) = readFile("$sums.new") =~ /^([0-9a-f]{128}) [ *]\Q$name\E$/m;
        if (!defined $want) {
            unlink "$sums.new";
            print "warning: the PDF is not checked, because there is no pubcheck for this computer ($system, $machine)\n";
            return '';
        }
        rename("$sums.new", $sums);
    } elsif (-f $sums) {
        ($want) = readFile($sums) =~ /^([0-9a-f]{128}) [ *]\Q$name\E$/m;
        $want //= '';
    }
    unlink "$sums.new";
    if (!-f $path || $want eq '' || fileSum($path) ne $want) {
        print "Getting the PDF checks (about 8 MB) ...\n";
        if ($want eq '' || !download("$pubcheckUrl/$name", "$path.new")) {
            unlink "$path.new";
            print "warning: the PDF is not checked, because the checks could not be downloaded from $pubcheckUrl\n";
            return '';
        }
        if (fileSum("$path.new") ne $want) {
            unlink "$path.new";
            print "warning: the PDF is not checked, because the SHA-512 sum of the downloaded checks is wrong. Try again in a few minutes\n";
            return '';
        }
        chmod 0755, "$path.new";
        rename("$path.new", $path) or die "error: cannot write $path: $!\n";
    }
    return $pubcheckReady = $path;
}

# download - Downloads a file with curl, as the Makefile does. Returns true
# if it worked.
sub download {
    my ($url, $path) = @_;
    return system('curl', '-fsL', '--max-time', '120', '-o', $path, $url) == 0;
}

# ------------------------------------------------------------------------
# last-call, public-review, approved, and published
# ------------------------------------------------------------------------

# editItem - Changes a work item for last-call, public-review, approved,
# or published. Returns true if registry.yaml changed.
sub editItem {
    my ($what) = @_;
    my ($id, $registry, $item) = pickItem() or return 0;
    my ($v, $version) = pickVersion($item, 0);
    my @drafts = versionDrafts($version);
    if (!@drafts) {
        print "Version $v of $id has no draft yet. Run make add-draft first.\n";
        return 0;
    }
    print "\n$id, version $v\n";

    if ($what eq 'published') {
        my $approval = ref $version->{approved} eq 'HASH' ? $version->{approved} : {};
        my $approved = dateDays($approval->{date});
        if (!defined $approved) {
            print "Version $v has not been approved yet (make approved). The publish tool needs the approval.\n";
            return 0 unless askYes('Record the publication anyway', 0);
        }
        print "It is recorded as published on $version->{published}.\n" unless isEmpty($version->{published});
        print "The publication date is the date on the cover page of the published document.\nThe Secretariat gives it to you.\n";
        my ($earliest, $why) = ($approved, "the approval (" . ($approval->{date} // '') . ")");
        my ($closes, $last) = lastClose($version);
        ($earliest, $why) = ($closes + 1, dayDate($closes + 1) . ", the day after the $last") if defined $closes && (!defined $earliest || $closes >= $earliest);
        my $date = askDate("Publication date of version $v", isEmpty($version->{published}) ? $today : $version->{published}, $earliest, $why, 1);
        print "\nThis will set published: $date for version $v in $registry.\n";
        return 0 unless askYes('Write it', 1);
        return editRegistry($registry, "version $v published on $date", sub { setVersionField($_[0], $v, 'published', $date) },
            sub { my $x = findVersion($_[0], $v); $x && ($x->{published} // '') eq $date }, "    published: $date   (in version $v)");
    }

    my ($n, $draft) = pickDraft($version);
    my $released = dateDays($draft->{released});
    print draftName($id, $v, $n) . ", released " . ($draft->{released} // '?') . "\n\n";

    if ($what eq 'approved') {
        my $approval = ref $version->{approved} eq 'HASH' ? $version->{approved} : {};
        print "The Working Group last approved draft $approval->{draft} on $approval->{date}.\n" unless isEmpty($approval->{date});
        my $date = askDate("Date the Working Group approved draft $n", $today, $released, "the release of draft $n ($draft->{released})", 1);
        my @fields = (['draft', "\"$n\""], ['date', $date]);
        my ($closes, $last) = lastClose($version);
        if (!defined $closes || dateDays($date) < $closes) {
            print "\nThis is before " . (defined $closes ? "the $last" : 'the draft had a Last Call or a Public Review')
                . ",\nso it is a conditional approval. It only counts if the draft does not change because of it.\nA new draft needs its own approval.\n";
        }
        print "\nThis will set, for version $v in $registry:\n\n    approved:\n      draft: \"$n\"\n      date: $date\n\n";
        return 0 unless askYes('Write it', 1);
        return editRegistry($registry, "version $v approved (draft $n, on $date)", sub { setVersionField($_[0], $v, 'approved', \@fields) },
            sub { my $x = findVersion($_[0], $v); $x && ref $x->{approved} eq 'HASH' && ($x->{approved}{draft} // '') eq $n && ($x->{approved}{date} // '') eq $date },
            "    approved:\n      draft: \"$n\"\n      date: $date   (in version $v)");
    }

    my $step = $what eq 'last-call' ? 'last_call' : 'public_review';
    my $stepName = $stepNames{$step};
    my $days = $stepDays{$step};
    my %f = ref $draft->{$step} eq 'HASH' ? %{$draft->{$step}} : ();
    if (!%f) {
        print "Opening a $stepName on draft $n.\n";
        $f{opens} = askDate('Opens', $today, $released, "the release of draft $n ($draft->{released})");
        $f{closes} = askDate('Closes (the last day comments are accepted)', dayDate(dateDays($f{opens}) + $days), dateDays($f{opens}), "opens ($f{opens})");
        my $length = dateDays($f{closes}) - dateDays($f{opens}) + 1;
        print "  Note: it lasts $length days. That is allowed, but before version $v is published, at least one $stepName must last at least $days days.\n" if $length < $days;
        if (dateDays($f{closes}) < dateDays($today)) {
            $f{recorded} = $today if askYes("It ended before today. Record it as held earlier and added today", 1);
        }
    } else {
        print "Draft $n has a $stepName from $f{opens} through $f{closes}"
            . (isEmpty($f{withdrawn}) ? '' : ", withdrawn on $f{withdrawn}")
            . (isEmpty($f{outcome}) ? '' : ", with the outcome \"$f{outcome}\"") . ".\n"
            . "A draft has only one $stepName. A new one needs a new draft (make add-draft).\n\n"
            . "  1. Change its dates\n  2. Withdraw it\n  3. Record its outcome\n  4. Cancel\n";
        my $choice = ask('Choose', '4');
        if ($choice eq '1') {
            $f{opens} = askDate('Opens', $f{opens}, $released, "the release of draft $n ($draft->{released})");
            $f{closes} = askDate('Closes', $f{closes}, dateDays($f{opens}), "opens ($f{opens})");
        } elsif ($choice eq '2') {
            $f{withdrawn} = askDate('Withdrawn on', isEmpty($f{withdrawn}) ? $today : $f{withdrawn}, dateDays($f{opens}), "opens ($f{opens})");
        } elsif ($choice eq '3') {
            my $outcome = '';
            while (1) {
                $outcome = ask('Outcome, a link starting with https:// or a short text, such as No comments received.', $f{outcome} // '');
                last if $outcome ne '' && $outcome !~ m{^http://}i;
                print "  Please give a link starting with https://, or a short text.\n";
            }
            $f{outcome} = $outcome;
        } else {
            return 0;
        }
    }
    my @fields = map { [$_, $_ eq 'outcome' ? yamlString($f{$_}) : $f{$_}] } grep { !isEmpty($f{$_}) } qw(opens closes withdrawn outcome recorded);
    my $lines = join('', "        $step:\n", map { "          $_->[0]: $_->[1]\n" } @fields);
    print "\nThis will set the $stepName of draft $n of version $v in $registry to:\n\n$lines\n";
    return 0 unless askYes('Write it', 1);
    return editRegistry($registry, "$stepName of draft $n set", sub { setDraftStep($_[0], $v, $n, $step, \@fields) },
        sub {
            my $d = findDraft($_[0], $v, $n);
            return 0 unless $d && ref $d->{$step} eq 'HASH';
            foreach my $k (qw(opens closes withdrawn outcome recorded)) {
                return 0 if ($d->{$step}{$k} // '') ne ($f{$k} // '');
            }
            return 1;
        }, "$lines   (under draft $n of version $v)");
}

sub findVersion {
    my ($item, $v) = @_;
    return undef unless $item && ref $item->{versions} eq 'ARRAY';
    foreach my $version (@{$item->{versions}}) {
        return $version if ref $version eq 'HASH' && ($version->{version} // '') eq $v;
    }
    return undef;
}

# ------------------------------------------------------------------------
# status
# ------------------------------------------------------------------------

# showStatus - Lists where each work item stands: the stage of its newest
# version, its latest draft, the Working Group Last Call and Public Review
# of that draft, the approval, and what the Working Methods still need
# before it can be published.
sub showStatus {
    my $now = dateDays($today);
    my $state = sub {
        my ($s) = @_;
        my $when = ($s->{opens} // '?') . ' through ' . ($s->{closes} // '?');
        return "withdrawn on $s->{withdrawn} ($when)" unless isEmpty($s->{withdrawn});
        my ($o, $c) = (dateDays($s->{opens}) // 0, dateDays($s->{closes}) // 0);
        return ($now < $o ? 'upcoming' : $now <= $c ? 'open' : 'closed') . ", $when" . (isEmpty($s->{outcome}) ? '' : ", outcome: $s->{outcome}");
    };
    my $any;
    foreach my $id (listDir($sourceDir)) {
        my $registry = "$sourceDir/$id/registry.yaml";
        next unless -f $registry;
        $any = 1;
        my $item = readRegistry($registry, readFile($registry), 1);
        if (!$item || ref $item->{versions} ne 'ARRAY') {
            print "$id: $registry cannot be read; run make check\n\n";
            next;
        }
        print "$id  " . ($item->{name} // '') . (isEmpty($item->{number}) ? '' : "  ($item->{number})") . "\n";
        my $version = (itemVersions($item))[-1] or next;
        my $v = $version->{version} // '';
        print "  version $v: " . versionStatus($version) . "\n";
        print "  started: $version->{started}\n" unless isEmpty($version->{started});
        my @drafts = versionDrafts($version);
        if (!@drafts) {
            print "  no draft yet (make add-draft)\n\n";
            next;
        }
        my $latest = $drafts[-1];
        print "  latest draft: " . draftName($id, $v, $latest->{draft} // '') . ", released " . ($latest->{released} // '?') . "\n";
        my %full;
        foreach my $step (qw(last_call public_review)) {
            print "  $stepNames{$step} of draft $latest->{draft}: " . $state->($latest->{$step}) . "\n" if ref $latest->{$step} eq 'HASH';
            foreach my $d (@drafts) {
                my $s = $d->{$step};
                next unless ref $s eq 'HASH' && isEmpty($s->{withdrawn});
                my ($o, $c) = (dateDays($s->{opens}), dateDays($s->{closes}));
                $full{$step} = 1 if defined $o && defined $c && $c < $now && $c - $o + 1 >= $stepDays{$step};
            }
        }
        my $approval = ref $version->{approved} eq 'HASH' ? $version->{approved} : {};
        print "  approved: draft $approval->{draft}, on $approval->{date}\n" unless isEmpty($approval->{date});
        print "  published: $version->{published}\n" unless isEmpty($version->{published});
        if (isEmpty($version->{published})) {
            my @needs;
            push @needs, "a $stepNames{$_} of at least $stepDays{$_} days that has closed" foreach grep { !$full{$_} } qw(last_call public_review);
            push @needs, "the approval of draft $latest->{draft} (make approved)" if ($approval->{draft} // '') ne ($latest->{draft} // '');
            my $list = @needs > 2 ? join(', ', @needs[0 .. $#needs - 1]) . ', and ' . $needs[-1] : join(' and ', @needs);
            print "  before publication, it still needs $list\n" if @needs;
        }
        print "\n";
    }
    print "There is no work item yet. Run make init-doc or make start-doc.\n" unless $any;
}
