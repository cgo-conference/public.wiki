#!/usr/bin/perl
use HTML::Entities qw(decode_entities);
use LWP::Simple qw(head);
use Scalar::Util qw(looks_like_number);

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
	    #system("wget http://dblp.uni-trier.de/db/$ctype/$conffile -P XML/ &> /dev/null") if (!-e "XML/".$conffile && $load);
	    system("wget http://dblp.uni-trier.de/db/$ctype/$conffile -P XML/") if (!-e "XML/".$conffile && $load);
	    if (!-e "XML/".$conffile) {
		print "Warning XML/$conffile missing\n";
		next;
	    }
	    open CONFFILE, "<XML/$conffile";
	    while (my $line = <CONFFILE>) {
		if ($line =~ /<author[^>]*>(.*)<\/author>/) {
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
	    #system("wget -P XML/ ".$url." &> /dev/null");
	    system("wget -P XML/ ".$url);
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

sub catname {
    my $author = shift @_; 
    my @author = split(" ",$author);
    my $last = pop @author;
    $last = (pop @author) . "_$last"  if (looks_like_number($last) || $last eq "Jr.");
    my $fl = lc(substr($last,0,1));
    my $catname = $last . ":" . join("_",@author);
    $catname =~ s/[.'-]/=/g;
    $catname =~ s/\((\w+)\)/$1/;
    $catname =~ s/&#227;/=atilde=/g;
    $catname =~ s/&#252;/=uuml=/g;
    $catname =~ s/&#246;/=ouml=/g;
    $catname =~ s/&#237;/=iacute=/g;
    $catname =~ s/&#225;/=aacute=/g;
    $catname =~ s/&#250;/=uacute=/g;
    $catname =~ s/&#235;/=euml=/g;
    $catname =~ s/&#233;/=eacute=/g;
    $catname =~ s/&#238;/=icirc=/g;
    $catname =~ s/&#228;/=auml=/g;
    $catname =~ s/&#233;/=eacute=/g;
    $catname =~ s/&#239;/=iuml=/g;
    $catname =~ s/&#232;/=egrave=/g;
    $catname =~ s/&#231;/=ccedil=/g;
    $catname =~ s/&#232;/=egrave=/g;
    $catname =~ s/&#214;/=Ouml=/g;
    $catname =~ s/&#243;/=oacute=/g;
    $catname =~ s/&#233;/=eacute=/g;
    $catname =~ s/&#224;/=agrave=/g;
    $catname =~ s/&#252;/=uuml=/g;
    $catname =~ s/&#223;/=szlig=/g;
    $catname =~ s/&#241;/=ntilde=/g;
    $catname =~ s/&#244;/=ocirc=/g;
    
    #$catname =~ s///g;
    #$catname =~ s///g;
    #$catname =~ s///g;

    
	
    return $catname;
}

sub http {
    my $author = shift @_;
    my $catname = catname($author);
    my $fl = lc(substr($catname,0,1));
    my $url = "https://dblp.org/pers/hd/$fl/$catname";
    load_xmlauthor($author);
    $author =~ s/\s\d*$//;
    return "[$author]($url)";    
}


sub load_xmlauthor {
    my $author = shift @_;
    my $catname = catname($author);
    my $fl = lc(substr($catname,0,1));
    my $url = "https://dblp.org/pers/xx/$fl/$catname.xml";
    my $authorfile = "XML/$catname.xml";
    if (!-e $authorfile) {
	#system("wget -P XML/ ".$url." &> /dev/null");
	system("wget -P XML/ ".$url);
	die "\nError: author=$author, url=$url" if (!-e $authorfile);
    } 
}
