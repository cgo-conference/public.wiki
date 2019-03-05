#!/usr/bin/perl
use HTML::Entities qw(decode_entities);

$now=2018;
$WHAT="cgo";
$myconf = "cgo";
$forceload = 0;
$minrelatedpublis = 3;
$reallyminrelatedpublis = 2;
$minmyconfpublis = 2;
$minsupermanpublisperyear = 5;
$mingoodmanpublis = 5;
$oldyear = $year-15;
$recent=$now-4;

$load=1 if (!-e ".loaded" || $forceload);

if ($WHAT eq "stats4pc") {
    %authors=make_stats("conf/cgo/cgo:2003-$now", "conf/pldi/pldi:1990-$now", "conf/cc/cc:1990-$now", "conf/cases/cases:2002-$now", "conf/pact/pact:1995-$now", "conf/micro/micro:1990-$now", "conf/lctrts/lctes:1998-$now", "journals/taco/taco:1-15", "conf/lcpc/lcpc:1991-2016");
    stats_for_pc();
} elsif ($WHAT eq "cgo") {
    %authors=make_stats("conf/cgo/cgo:2003-$now");
    stats_for_cgo();
}
    
sub make_stats() {
    my @dblp_list=@_;
    my %authors=();
    foreach my $publi (@dblp_list) {
	die "publi=$publi" if (!($publi =~ /(\w+\/\w+)\/(\w+)\:(\d+)-(\d+)/));
	my ($ctype,$conf,$ymin,$ymax)=($1,$2,$3,$4);
	for (my $year=$ymin;$year<=$ymax;$year++) {
	    my $conffile = "$conf$year.xml";
	    system("wget http://dblp.uni-trier.de/db/$ctype/$conffile -P XML/ &> /dev/null") if (!-e "XML/".$conffile && $load);
	    if (!-e "XML/".$conffile) {
		print "Warning XML/$conffile missing\n";
		next;
	    }
	    open CONFFILE, "<XML/$conffile";
	    while (my $line = <CONFFILE>) {
		if ($line =~ /<author>(.*)<\/author>/) {
		    #$name=decode_entities($1);
		    $name=$1;
		    $authors{$name}{$conf."publis"}++;
		    $authors{$name}{$conf."publisperyear"}{$year}++;
		    $authors{$name}{$conf."mostrecent"}=$year;
		    $authors{$name}{$conf."recentpublis"}++ if ($year>$recent);
		    $authors{$name}{isjunior}=1 if (not defined ($authors{$name}{isjunior}));
		    $authors{$name}{relatedpublis}++;
		    $authors{$name}{isjunior}=0 if ($year<$recent);
		    $authors{$name}{isgoodjunior}=0 if ($year<$recent);
		    $authors{$name}{isgoodjunior}=1 if ($authors{$name}{isjunior} && $authors{$name}{relatedpublis}>$mingoodmanpublis);
		} 
	    }
	}
    }
    system("touch .loaded") if ($load);
    return %authors;
}
    
sub stats_for_pc() {
    my $index=0;
    foreach my $author (sort {$authors{$a}{$myconf."publis"} <=> $authors{$b}{$myconf."publis"}} keys %authors) {
	#    $force = ($author eq "Campanoni:Simone");
	$force = 1;
	next if (!$force && $authors{$author}{$myconf."publis"} < $minrelatedpublis && !$authors{$author}{isjunior});
	next if (!$force && $authors{$author}{$myconf."publis"} < $reallyminrelatedpublis);
	next if (!$force && !defined $authors{$author}{$myconf."recentpublis"});
	my $authorfile = "XML/$author.xml";
	if (!-e $authorfile) {
	    my $url = "http://dblp.uni-trier.de/pers/xx/".lc(substr($author,0,1))."/".$author.".xml";
	    system("wget -P XML/ ".$url." &> /dev/null");
	    die "author=$author, url=$url" if (!-e $authorfile);
	}
	open AUTHORFILE, "<$authorfile";
	while (my $line=<AUTHORFILE>) {
	    $authors{$author}{publis}++ if ($line =~ /key=/);
	    $authors{$author}{minyear}=$1 if ($line =~ /<year>(\d+)<\/year>/ 
					      && (!defined $authors{$author}{minyear} || $authors{$author}{minyear}>$1));
	}
	$authors{$author}{isjunior}=0 if ($authors{$author}{minyear}<$recent);
	next if (!$force && $authors{$author}{$myconf."publis"} < $minrelatedpublis && !$authors{$author}{isjunior});
	
	
	print ++$index,". ";
	print $authors{$author}{name}, "(", $authors{$author}{$myconf."publis"}, "/" , $authors{$author}{relatedpublis}, "/" , $authors{$author}{publis}, "): ";
	if ($authors{$author}{isgoodjunior}) {
	    print "superjunior(",$authors{$author}{minyear},") ";
	} elsif ($authors{$author}{isjunior}) {
	    print "junior(",$authors{$author}{minyear},") ";
	} elsif ($authors{$author}{publis}/($now-$authors{$author}{minyear})>$minsupermanpublis) {
	    print "superman(",$authors{$author}{minyear},") " ;
	} elsif ($authors{$author}{relatedpublis}>$mingoodmanpublisperyear && $authors{$author}{minyear}<$oldyear) {
	    print "senior(",$authors{$author}{minyear},") " ;
	} else {
	    print $authors{$author}{minyear};
	}
	print "\n";
    }
}

sub stats_for_cgo() {
    my $index=0;
    foreach my $author (sort {$authors{$b}{$myconf."publis"} <=> $authors{$a}{$myconf."publis"}} keys %authors) {	
	last if ($authors{$author}{$myconf."publis"} < $minmyconfpublis);
	print ++$index,". ";
	print $author, ": ", $authors{$author}{$myconf."publis"}, " papers \@CGO: ";
	foreach my $year (sort {$b <=> $a} keys %{$authors{$author}{$myconf."publisperyear"}}) {
	    print $year . pretty_times($authors{$author}{$myconf."publisperyear"}{$year}) . " ";
	}
	print "\n";
    }
}

sub pretty_times() {
    my $prod = shift @_;
    return (($prod>1) ? "x$prod" : "");
}
