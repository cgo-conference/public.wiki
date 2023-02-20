#!/usr/bin/perl

$now=2022;
$WHAT="cgo";
$myconf = "cgo";
$forceload = 1;
$minrelatedpublis = 3;
$reallyminrelatedpublis = 2;
$minmyconfpublis = 1;
$minsupermanpublisperyear = 5;
$mingoodmanpublis = 5;
$oldyear = $year-15;
$recent=$now-4;

$load=1 if (!-e ".loaded" || $forceload);

if ($WHAT eq "stats4pc") {
    %authors=make_stats("conf/cgo/cgo:2003-$now", "conf/pldi/pldi:1990-$now", "conf/cc/cc:1990-$now", "conf/cases/cases:2002-$now", "conf/IEEEpact/pact:1995-$now", "conf/IEEEpact/IEEEpact:1996-1998", "conf/micro/micro:1990-$now", "conf/lctrts/lctes:1998-$now", "journals/taco/taco:1-19", "conf/lcpc/lcpc:1991-2021");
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
	    my $syear = sprintf("%02d", $year % 100);
	    my $conffile = "$conf$year.xml";
	    my $sconffile = "$conf$syear.xml";
	    
	    if (!(`ls -1 XML/*$conf*$syear.xml 2> /dev/null` || `ls -1 XML/*$conf*$year.xml 2> /dev/null`)) {
		system("wget http://dblp.org/db/$ctype/$conffile -P XML/") if (!-e "XML/$conffile" && $load);
		system("wget http://dblp.org/db/$ctype/$sconffile -P XML/") if (!-e "XML/$sconffile" && $load);
	    }
	    if ($conffile=`ls -1 XML/*$conf*$year.xml 2> /dev/null`) {
		open CONFFILE, "<$conffile";
	    } elsif ($conffile=`ls -1 XML/*$conf*$syear.xml 2> /dev/null`) {
		open CONFFILE, "<$conffile";
	    } else {
		print STDERR "Warning XML/*$conf*$syear.xml missing\n";
		next;
	    }
	    while (my $line = <CONFFILE>) {
		if ($line =~ /<author[^>]*>(.*)<\/author>/) {
		    $name=$1;
		    if ($line =~ /<author[^>]*pid=\"([^\"]+)\">/) {
			$pid=$1;
			$authors{$name}{pid}=$pid;
		    }
#		    print "$name $conf $year\n" if ($name =~ /Rastello/);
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
#	$force = ($author =~ /Rastello/);
	next if (!$force && $authors{$author}{$myconf."publis"} < $minrelatedpublis && !$authors{$author}{isjunior});
	next if (!$force && $authors{$author}{$myconf."publis"} < $reallyminrelatedpublis);
	next if (!$force && !defined $authors{$author}{$myconf."recentpublis"});
	my $authorfile = load_xmlauthor($author);
	open AUTHORFILE, "<$authorfile";
	while (my $line=<AUTHORFILE>) {
	    $authors{$author}{publis}++ if ($line =~ /key=/);
	    $authors{$author}{minyear}=$1 if ($line =~ /<year>(\d+)<\/year>/ 
					      && (!defined $authors{$author}{minyear} || $authors{$author}{minyear}>$1));
	}
	$authors{$author}{isjunior}=0 if ($authors{$author}{minyear}<$recent);
	next if (!$force && $authors{$author}{$myconf."publis"} < $minrelatedpublis && !$authors{$author}{isjunior});
	
	
	print ++$index,". ";
	print http($author), ": ", "$myconf:", $authors{$author}{$myconf."publis"}, ", related:" , $authors{$author}{relatedpublis}, ", all:" , $authors{$author}{publis}, ", #years: ", $now-$authors{$author}{minyear}+1, ", #per_year: ", sprintf("%.1f",$authors{$author}{publis}/($now-$authors{$author}{minyear}+1)), "\n";
    }
}

sub stats_for_cgo() {
    my $index=0;
    my %activity = ();
    foreach my $author (keys %authors) {
 	my $howmany = $authors{$author}{$myconf."publis"};
	$activity{$howmany}{$author}++;
	if ($howmany == 1) {
	    my $year = (keys %{$authors{$author}{$myconf."publisperyear"}})[0];
	    $peryear{$year}{$author}++;
	}
	if ($howmany == 2) {
	    my $year = (sort {$b <=> $a} keys %{$authors{$author}{$myconf."publisperyear"}})[0];
	    $perlastyear{$year}{$author}++;
	}
    }
    my $sep="";
    foreach my $howmany (sort {$b <=> $a} keys %activity) {
	last if ($howmany < $minmyconfpublis);
	print "$sep### $howmany publications \@CGO\n";
	if ($howmany>2) {
	    $sep="\n";
	    foreach my $author (sort {$a cmp $b} keys %{$activity{$howmany}}) {
		@years = ();
		foreach my $year (sort {$b <=> $a} keys %{$authors{$author}{$myconf."publisperyear"}}) {
		    push @years, $year . pretty_times($authors{$author}{$myconf."publisperyear"}{$year});
		}
		print ++$index,". ",http($author)," (",join(" ",@years),")\n";
	    }
	} elsif ($howmany>1) {
	    foreach my $year (sort {$b <=> $a} keys %perlastyear) {
		print "* **Last in $year**: ";
		my $sep = "";
		foreach my $author (sort {$a cmp $b} keys %{$perlastyear{$year}}) {
		    print $sep.http($author);
		    $sep = ", ";
		}
		print "\n";
	    }
	} else {
	    foreach my $year (sort {$b <=> $a} keys %peryear) {
		print "* **In $year**: ";
		my $sep = "";
		foreach my $author (sort {$a cmp $b} keys %{$peryear{$year}}) {
		    print $sep.http($author);
		    $sep = ", ";
		}
		print "\n";
	    }
	}
    }
}

sub compare_author {
    my ($a, $b) = @_;
    return (({$authors{$b}{$myconf."publis"} <=> $authors{$a}{$myconf."publis"}}) || ($a cmp $b));
}
    
sub pretty_times {
    my $prod = shift @_;
    return (($prod>1) ? "x$prod" : "");
}


sub http {
    my $author = shift @_;
    my $pid=$authors{$author}{pid};
    my $url = "https://dblp.org/pid/${pid}.xml";
    load_xmlauthor($author);
    return "[$author]($url)";    
}


sub load_xmlauthor {
    my $author = shift @_;
    my $pid = $authors{$author}{pid};
    if ($pid =~ /(.*)\/[^\/]+$/) {
	$p = $1;
	$id = $2;
    } else { die "Unrecognized pid format $pid"; } 
    my $authorfile = "XML/${pid}.xml";
    if (!-e $authorfile) {
	my $url = "http://dblp.org/pid/${pid}.xml";
	my $wget = "wget -P XML/$p/ $url ";
	system($wget);
	die "author=$author, url=$url, pid=$pid, wget=[$wget]" if (!-e $authorfile);
    }
    return $authorfile;
}
