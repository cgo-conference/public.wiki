#!/usr/bin/perl

my @lists=`ls PC*.list`;
foreach my $PCyear (sort @lists) {
    my $year;
    if ($PCyear =~ /PC(\d+)\.list/) {
	$year=$1;
    } else {die "pb parsing file name $PCyear"; }
    my @members = `cat $PCyear`;
    foreach my $member (@members) {
	my $name, $affiliation;
	chomp($member);
	if ($member =~ /^(.*[^\s])\s*\((.*)\)\s*$/) {
	    ($name,$affiliation)=($1,$2);
	} elsif ($member =~ /^([^,]*[^\s])\s*,\s*([^,]*[^\s])\s*$/) {
	    ($name,$affiliation)=($1,$2);
	} elsif ($member =~ /^\s*$/) {
	    next;
	} else {
	    die "pb parsing line [$member] in file $PCyear"
	}
	$pastmembers{$name}{years}{$year}++;
	$pastmembers{$name}{affiliation}=$affiliation;
    }
}

foreach my $member (sort keys %pastmembers) {
    print "$member ($pastmembers{$member}{affiliation}): ", join(", ", sort keys %{$pastmembers{$member}{years}}), "\n";
}
