#!/bin/sh
perl members2content.pl > content.tex
pdflatex timeline
