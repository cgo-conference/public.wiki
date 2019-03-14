#!/opt/local/bin/perl

my $now = 2020;
my %members = ();
open (my $membersfile, "<members.list") or die "Can't open members.list\n";
while (my $memberhist = <$membersfile>) {
    chomp($memberhist);
    $memberhist =~ s/([^:]+):\s*// || die "Can't parse name in $memberhist";
    $members{$1}=$memberhist;
}
my $isactive=1;
foreach my $member (sort memberrecent keys %members) {
    my $services = $members{$member};
    if ($isactive && not current($services)) {
	print "\\ganttnewline[thick]";
	$isactive=0;
    } else {
	print "$newline";
    }
    $member = "\{\\bf $member\}" if ($isactive);
    while ($services =~ s/\s*(?:El|Re):(\d+)(?:-(\d+))?\s*//) {
	my ($start,$end)=(int($1),$2 ? int($2) : int($1)+3 );
	print "\\ganttscbar{$member}{$start}{$end} ";
	$member = "";
    }
    while ($services =~ s/\s*El\*:(\d+)(?:-(\d+))?\s*//) {
	my ($start,$end)=(int($1),$2 ? int($2) : int($1)+3 );
	print "\\ganttsccbar{$member}{$start}{$end} ";
	$member = "";
    }
    while ($services =~ s/\s*GC:(\d+)\s*//) {
	my $year = $1;
	print "\\ganttgcbar{$member}{$year}{$year} " if ($member);
	print "\\ganttgcbar[inline]{GC}{$year}{$year} ";
	$member = "";
    }
    while ($services =~ s/\s*PC:(\d+)\s*//) {
	my $year = $1;
	print "\\ganttpcbar{$member}{$year}{$year} " if ($member);
	print "\\ganttpcbar[inline]{PC}{$year}{$year} ";
	$member = "";
    }
    $newline = "\\\\\n";
}

sub memberrecent ($$) {
    my ($b, $a) = @_;
    my @a = split(' ',$members{$a});
    my @b = split(' ',$members{$b});
    #print "compare $a ", $members{$a}, " / ", "$b, ", $members{$b},"\n";
    my ($lasta,$lastb) = ($a[0],$b[0]);
    foreach $entry (@a) { $lasta=$entry if (recent($lasta,$entry)<0);}
    foreach $entry (@b) { $lastb=$entry if (recent($lastb,$entry)<0);}
    #print "\t $lasta versus $lastb => ", recent($lasta, $lastb), "\n";
    return recent($lasta,$lastb);
}

sub recent {
    my ($a, $b) = @_;
    my ($aw,$ay) = split(':',$a);
    my ($bw,$by) = split(':',$b);
    if ($aw ~~ ["El", "El*", "Re"]) {
	$ay=~ /(\d+)(?:\-(\d+))?/;
	$ay = $2 ? int($2) : int($1)+3;
    }
    if ($bw ~~ ["El", "El*", "Re"]) {
	$by=~ /(\d+)(?:\-(\d+))?/;
	$by = $2 ? int($2) : int($1)+3;
    }
    print "\t\tcompare $a / $b: " if ($DEBUG);
    if ($aw ~~ ["El", "El*", "Re"] && $bw ~~ ["PC", "GC"]) {
	return debug(1,1) if (int($ay)>$now);
	return debug(1,2) if (int($ay) == int($by));
	return debug((int($ay) <=> int($by)),3);
    }
    if ($bw ~~ ["El", "El*", "Re"] && $aw ~~ ["PC", "GC"]) {
	return debug(-1,4) if (int($by)>$now);
	return debug(-1,5) if (int($by) == int($ay));
	return debug(int($ay) <=> (int($by)),6);
    }
    if ($aw ~~ ["PC", "GC"] && $bw ~~ ["PC", "GC"]) {
	return debug((int($ay)<=>int($by)),7);
    }
    if ($bw ~~ ["El", "El*", "Re"] && $aw ~~ ["El", "El*", "Re"]) {
	if (int($ay)==int($by)) {
	    return debug(1,8) if ($aw eq "El*");
	    return debug(-1,9) if ($bw eq "El*");
	    return debug(0,10);
	}
	return debug((int($ay)<=>int($by)),11);
    }
    die "error $ay $by";
}

sub current {
    my $services = shift @_;
    my @services = split(' ',$services);
    foreach $entry (@services) { return 1 if (recent("PC:$now",$entry)<=0);}
    return 0;
}

sub debug {
    my $ret = shift @_;
    print "\t return $ret ", @_, "\n" if ($DEBUG);
    return $ret;
}
