#!/usr/bin/perl
# exact text swaps from standard input:  FILE name / <<<< old ==== new >>>>   each old text must be there exactly once
use strict; my $f=''; my %t; my $in=do{local $/;<STDIN>}; $in=~s/\r//g; my $bad=0;
while($in=~/\G(?:FILE (\S+)\n|<<<<\n(.*?)\n====\n(.*?)\n?>>>>\n|\n)/gcs){ if(defined $1){$f=$1; unless(exists $t{$f}){open my $h,'<:raw',$f or die "no $f"; local $/; $t{$f}=<$h>;} next} next unless defined $2; my($o,$n)=($2,$3); my $c=()=$t{$f}=~/\Q$o\E/g; if($c!=1){print "$f: found $c times: ".substr($o,0,90)."\n";$bad++;next} my $i=index($t{$f},$o); substr($t{$f},$i,length $o)=$n; }
print "stopped reading at: ".substr($in,pos($in)//0,80)."\n" if (pos($in)//0)<length $in; for(keys %t){open my $h,'>:raw',$_;print $h $t{$_};} print "swaps failed: $bad\n" if $bad;
