#!/usr/bin/perl

$md4wiki=1;

my ($minyear,$maxyear)=(2100, 2000);
my @lists=`ls PastPCs/PC*.list`;
foreach my $PCyear (sort @lists) {
    my $year;
    if ($PCyear =~ /PastPCs\/PC(\d+)\.list/) {
	$year=$1;
    } else {die "pb parsing file name $PCyear"; }
    $minyear=$year<$minyear ? $year : $minyear;
    $maxyear=$year>$maxyear ? $year : $maxyear;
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
	$pcmembers{$year}{$name}++;
    }
}

if ($md4wiki) {
    print "# Past PC Members ($minyear-$maxyear)\n\n";

    foreach my $member (sort keys %pastmembers) {
	print "* $member ($pastmembers{$member}{affiliation}): ", join(", ", sort keys %{$pastmembers{$member}{years}}), "\n";
    }
} else {
    $diffyears=2;
    print "Percentage of PC members who served the last $diffyears years\n";
    foreach my $year (sort keys %pcmembers) {
	next if $year<$minyear+$diffyears;
	$old=0; $total=0;
	foreach my $member (keys %{$pcmembers{$year}}) {
	    $total+=1;
	    for ($pastyear=$year-$diffyears;$pastyear<$year;$pastyear+=1) {
		if (defined $pastmembers{$member}{years}{$pastyear}) {
		    $old+=1;
		    last;
		}
	    }
	}
	print "$year: ", int(100*$old/($total)), "% ($old/$total)\n";
    }
}
