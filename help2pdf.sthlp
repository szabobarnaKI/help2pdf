{smcl}
{* *! version 0.2.1  28nov2026}{...}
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
{synopt:{opt view:er}}translate through the Viewer ({cmd:Viewer2pdf}) instead of {cmd:smcl2pdf}{p_end}
{synopt:{opt page:break}}start each source on a new page{p_end}
{synopt:{opt nosep:arator}}do not draw a line between concatenated sources{p_end}
{synopt:{opt keepview:er}}with {opt viewer}: leave the Viewer window open{p_end}
{synopt:{opt keep:smcl(filename)}}keep the combined SMCL file under {it:filename}{p_end}
{synopt:{it:translator_options}}any other {cmd:smcl2pdf}/{cmd:Viewer2pdf} option, e.g.
{cmd:headertext(}{it:string}{cmd:)}{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:help2pdf} finds the help file of each {it:source}, writes them into one
temporary SMCL file, and runs

{phang2}
{cmd:translate} {it:smclfile} {it:target}{cmd:.pdf, translator(smcl2pdf) logo(off) header(off) fontsize(8)}

{pstd}
on the page of the Stata PDF manuals, 6.125 x 8.75 inches, with margins of
0.375 inches left and right and 0.5 inches top and bottom. At {cmd:fontsize(8)}
about 79 columns fit on a line; {cmd:smcl2pdf} wraps paragraphs at the page
width.

{pstd}
With option {opt viewer}, the help is opened in the Viewer and translated with
{cmd:translate @Viewer ..., translator(Viewer2pdf)}, as in earlier versions.
{cmd:Viewer2pdf} wraps paragraphs at the width of the Viewer window, so with a
wide Viewer the text runs off the right edge of a small page.

{pstd}
{cmd:translate} does not accept {cmd:pagewidth()} and ignores the margin
options, so {cmd:help2pdf} stores the page size and margins with
{cmd:translator set} and puts your stored settings back afterwards, also when
the translation fails. Should Stata stop in between (e.g. you press Break), type
{cmd:translator reset smcl2pdf} (or {cmd:Viewer2pdf}) to return to Stata's
defaults.

{pstd}
If several sources are given, their help files are concatenated in that
temporary file, so the result is a single PDF.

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
{opt pagewidth()}, {opt pageheight()}, {opt lmargin()}, {opt rmargin()},
{opt tmargin()} and {opt bmargin()} override the defaults listed above; sizes
are in inches. Type these options in full. {opt pagewidth()} and
{opt pageheight()} are used only with {cmd:pagesize(custom)}; a named size such
as {cmd:pagesize(letter)} or {cmd:pagesize(A4)} replaces them. All other options
are passed unchanged to {cmd:translate}; see {cmd:translator query smcl2pdf}.

{phang}
{opt viewer} uses the Viewer and {cmd:Viewer2pdf} instead of {cmd:smcl2pdf}.
Narrow the Viewer window first if lines run off the page.

{phang}
{opt pagebreak} starts each source on a new page. It inserts the SMCL tag
{cmd:{c -(}newpage{c )-}} between sources instead of the separator line. The tag
is undocumented in Stata but works with both {cmd:smcl2pdf} and
{cmd:Viewer2pdf} (tested on Stata 19).

{phang}
{opt noseparator} suppresses the horizontal line inserted between sources.

{phang}
{opt keepviewer} (with {opt viewer}) leaves the Viewer page open. By default {cmd:help2pdf}
closes only the page it opened (with
{cmd:window manage close viewer "}{it:command}{cmd:"}); your other Viewer pages
stay open.

{phang}
{opt keepsmcl(filename)} saves the SMCL file that is translated, which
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
Option {opt viewer} needs the Stata GUI (the Viewer).


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. help2pdf regress}{p_end}
{phang2}{cmd:. help2pdf regress logit probit using models.pdf, replace}{p_end}
{phang2}{cmd:. help2pdf "C:\ado\personal\mycmd.sthlp" summarize using docs, fontsize(9) pagesize(A4)}{p_end}
{phang2}{cmd:. help2pdf regress, header(on) logo(on) replace}{p_end}
{phang2}{cmd:. help2pdf regress using reg_letter, pagesize(letter) lmargin(1) rmargin(1) replace}{p_end}
{phang2}{cmd:. help2pdf regress using reg_viewer, viewer replace}{p_end}
