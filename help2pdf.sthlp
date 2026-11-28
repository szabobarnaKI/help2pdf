{smcl}
{* *! version 0.1.9  28nov2026}{...}
{viewerjumpto "Syntax" "help2pdf##syntax"}{...}
{viewerjumpto "Description" "help2pdf##description"}{...}
{viewerjumpto "Options" "help2pdf##options"}{...}
{viewerjumpto "Remarks" "help2pdf##remarks"}{...}
{viewerjumpto "Examples" "help2pdf##examples"}{...}
{title:Title}

{phang}
{bf:help2pdf} {hline 2} Translate Stata help files to a single PDF


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:help2pdf}
{it:source} [{it:source} ...]
[{cmd:using} {it:{help filename}}]
[{cmd:,} {it:options}]

{pstd}
where {it:source} is either a command name (e.g. {cmd:regress}) or the path of a
help file ({cmd:.sthlp}, {cmd:.hlp}, {cmd:.smcl}). Paths containing spaces must be
enclosed in double quotes.

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt replace}}overwrite an existing PDF{p_end}
{synopt:{opt logo(on|off)}}show the Stata logo; default {cmd:logo(off)}{p_end}
{synopt:{opt header(on|off)}}show the page header; default {cmd:header(off)}{p_end}
{synopt:{opt fontsize(#)}}font size in points; default {cmd:fontsize(8)}{p_end}
{synopt:{opt pagesize(size)}}{cmd:custom} (default), {cmd:letter}, {cmd:A4}, ...{p_end}
{synopt:{opt pagewidth(#)}}page width in inches; default {cmd:6.125}{p_end}
{synopt:{opt pageheight(#)}}page height in inches; default {cmd:8.75}{p_end}
{synopt:{opt lmargin(#)}, {opt rmargin(#)}}left and right margin in inches; default {cmd:0.375}{p_end}
{synopt:{opt tmargin(#)}, {opt bmargin(#)}}top and bottom margin in inches; default {cmd:0.5}{p_end}
{synopt:{opt page:break}}start each source on a new page{p_end}
{synopt:{opt nosep:arator}}do not draw a line between concatenated sources{p_end}
{synopt:{opt keepview:er}}leave the Viewer window open after translating{p_end}
{synopt:{opt keep:smcl(filename)}}keep the combined SMCL file under {it:filename}{p_end}
{synopt:{it:translator_options}}any other {cmd:Viewer2pdf} option, e.g.
{cmd:headertext(}{it:string}{cmd:)}{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:help2pdf} finds the help file of each {it:source}, opens it in the Viewer
and runs

{phang2}
{cmd:translate @Viewer} {it:target}{cmd:.pdf, translator(Viewer2pdf) logo(off) header(off) fontsize(8)}
{cmd:lmargin(0.375) rmargin(0.375) tmargin(0.5) bmargin(0.5)}

{pstd}
on a custom page of 6.125 x 8.75 inches. {cmd:translate} does not accept
{cmd:pagewidth()} and {cmd:pageheight()}, so {cmd:help2pdf} stores the custom
size with {cmd:translator set Viewer2pdf} and puts your stored
{cmd:pagesize}, {cmd:pagewidth} and {cmd:pageheight} back afterwards. To read
them, it runs {cmd:translator query Viewer2pdf}, whose table is shown in the
Results window.

{pstd}
The page size is that of the Stata PDF manuals (6.125 x 8.75 inches). The side
margins leave room for the 80-column lines of help files at {cmd:fontsize(8)}.

{pstd}
If several sources are given, their help files are concatenated into one
temporary SMCL file first, so the result is a single PDF.

{pstd}
If {cmd:using} is omitted, the PDF is written to the current directory and named
after the first source, e.g. {cmd:regress.pdf}. A {cmd:.pdf} extension is added
when missing.


{marker options}{...}
{title:Options}

{phang}
{opt replace} permits {cmd:help2pdf} to overwrite an existing file.

{phang}
{opt logo()}, {opt header()}, {opt fontsize()}, {opt pagesize()},
{opt pagewidth()}, {opt pageheight()} and the four margin options override the
defaults listed above. {opt pagewidth()} and {opt pageheight()} are used only
with the custom page. Type these options in full; an abbreviation is passed on
as an extra option next to the default. A named {opt pagesize()}, such as
{cmd:pagesize(letter)} or {cmd:pagesize(A4)}, drops the default page width and
height. A larger {opt fontsize()} on the default page may wrap long lines;
use {cmd:pagesize(A4)} or wider margins in that case. All other options are passed unchanged to {cmd:translate}; see
{cmd:translator query Viewer2pdf} for the full list.

{phang}
{opt pagebreak} starts each source on a new page. It inserts the SMCL tag
{cmd:{c -(}newpage{c )-}} between sources instead of the separator line. The tag
is undocumented in Stata, so check the result.

{phang}
{opt noseparator} suppresses the horizontal line inserted between sources.

{phang}
{opt keepviewer} leaves the Viewer page open. By default {cmd:help2pdf}
closes only the page it opened (with
{cmd:window manage close viewer "}{it:command}{cmd:"}); your other Viewer pages
stay open.

{phang}
{opt keepsmcl(filename)} saves the SMCL file that is sent to the Viewer, which
is useful for checking how sources were combined.


{marker remarks}{...}
{title:Remarks}

{pstd}
Command names are resolved with {cmd:findfile} {it:name}{cmd:.sthlp} (then
{it:name}{cmd:.hlp}) along the ado-path. Abbreviations ({cmd:reg}) and help
aliases are not resolved; give the full name or the path of the help file.

{pstd}
{cmd:INCLUDE help} {it:name} lines in the help files are replaced by the
contents of {it:name}{cmd:.ihlp}, as the Viewer does for {cmd:help}.

{pstd}
Old-style plain-text {cmd:.hlp} files are inserted in {cmd:{c -(}asis{c )-}} mode.

{pstd}
The command needs the Stata GUI (the Viewer); it does not work in batch mode or
console Stata.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. help2pdf regress}{p_end}
{phang2}{cmd:. help2pdf regress logit probit using models.pdf, replace}{p_end}
{phang2}{cmd:. help2pdf "C:\ado\personal\mycmd.sthlp" summarize using docs, fontsize(9) pagesize(A4)}{p_end}
{phang2}{cmd:. help2pdf regress, header(on) logo(on) replace}{p_end}
{phang2}{cmd:. help2pdf regress using reg_letter, pagesize(letter) lmargin(1) rmargin(1) replace}{p_end}
