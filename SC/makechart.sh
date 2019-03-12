#!/bin/sh
perl members2content.pl > content.tex
pdflatex timeline
pdf2ps timeline.pdf 
echo "quit" | gs -sDEVICE=jpeg -sOutputFile=timeline.jpg -r300 timeline.ps

