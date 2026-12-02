#!/usr/bin/perl
# Extract per-year conference TOC files (XML/<conf><year>.xml) from the full dblp dump.
#
# dblp.org web pages (db/conf/..., pid/...) are now behind an anti-bot challenge, so
# wget no longer works. The full dump is still downloadable:
#   wget https://dblp.org/xml/dblp.xml.gz
#   ./dblp-extract.pl dblp.xml.gz cgo 2023 2026
# Output keeps the format of the old TOC files: non-ASCII characters as numeric
# entities (&#227;), one <author pid="...">Name</author> per line.

use strict;
use warnings;
use HTML::Entities;

my ($dump, $conf, $ymin, $ymax) = @ARGV;
die "usage: $0 dblp.xml.gz conf ymin ymax\n" unless defined $ymax;

open my $in, "-|", "gzip", "-dc", $dump or die "cannot read $dump: $!";
my (%records, %pid, $rec, $year, $home);
my $start = qr/<(?:article|inproceedings|proceedings|book|incollection|phdthesis|mastersthesis|www|data) /;
while (my $chunk = <$in>) {
    # several records may share a line: "</inproceedings><inproceedings ..."
    $chunk =~ s/(<\/\w+>)($start)/$1\n$2/g;
    for my $line (split /(?<=\n)/, $chunk) {
        if ($line =~ /^$start/) {
            undef $rec; undef $year; undef $home;
            $rec = "" if $line =~ /^<(?:inproceedings|proceedings) /;
            $home = $1 if $line =~ /^<www [^>]*key="homepages\/([^"]+)"/;
        }
        # person records: map every name (and alias) to its pid
        $pid{$1} //= $home if defined $home && $line =~ m{<author[^>]*>(.*)</author>};
        next unless defined $rec;
        $rec .= $line;
        $year = $1 if $line =~ m{<url>db/conf/\Q$conf\E/\Q$conf\E(\d{4})\.html};
        if ($line =~ m{</(?:inproceedings|proceedings)>}) {
            push @{$records{$year}}, $rec if defined $year && $year >= $ymin && $year <= $ymax;
            undef $rec;
        }
    }
}
close $in;

for my $y ($ymin .. $ymax) {
    if (!$records{$y}) { print STDERR "No $conf $y records in dump\n"; next; }
    my $file = "XML/$conf$y.xml";
    open my $out, ">", $file or die "cannot write $file: $!";
    print $out "<bht key=\"db/conf/$conf/$conf$y.bht\" title=\"\U$conf\E $y\">\n<dblpcites>\n";
    for my $r (@{$records{$y}}) {
        $r =~ s{<(author|editor)([^>]*)>(.*?)</\1>}{
            my ($t, $a, $n) = ($1, $2, $3);
            $a .= " pid=\"$pid{$n}\"" if defined $pid{$n} && $a !~ /pid=/;
            "<$t$a>$n</$t>" }ge;
        $r = decode_entities($r);          # dump uses named entities (&atilde;)
        $r =~ s/([^\x00-\x7f])/'&#'.ord($1).';'/ge;
        $r =~ s/&(?!#\d+;)/&amp;/g;
        print $out "<r>$r</r>\n";
    }
    print $out "</dblpcites>\n</bht>\n";
    close $out;
    printf STDERR "%s: %d records\n", $file, scalar @{$records{$y}};
}
