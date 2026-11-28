*! version 0.2.0  28nov2026
*! help2pdf: translate one or more Stata help files to a single PDF
program define help2pdf
	version 15

	syntax anything(name=sources id="command name or help file") [using/] ///
		[, REPLACE LOGO(passthru) HEADER(passthru) FONTSIZE(passthru)     ///
		   pagesize(string) pagewidth(real 6.125) pageheight(real 8.75)   ///
		   lmargin(real 0.375) rmargin(real 0.375)                        ///
		   tmargin(real 0.5) bmargin(real 0.5)                            ///
		   VIEWer NOSEParator PAGEbreak KEEPsmcl(string) KEEPVIEWer * ]

	// ---- defaults; user-specified values override -------------------------
	if `"`logo'"'     == "" local logo     "logo(off)"
	if `"`header'"'   == "" local header   "header(off)"
	if `"`fontsize'"' == "" local fontsize "fontsize(8)"
	// Page of the Stata PDF manuals: 6.125 x 8.75 in (441 x 630 pt); side
	// margins of 3/8 in leave room for ~79 columns at fontsize(8).
	// Findings (Stata 19):
	//  - translate rejects pagewidth()/pageheight() and ignores the margin
	//    options -> page size and margins are stored with "translator set"
	//    and the user's stored values are restored afterwards;
	//  - pagewidth can only be set while pagesize is custom;
	//  - Viewer2pdf wraps paragraphs at the Viewer WINDOW width, so lines run
	//    off a small page -> default is smcl2pdf on the help file, which wraps
	//    at the page width; option viewer keeps the Viewer2pdf route.
	if `"`pagesize'"' == "" local pagesize custom
	if lower(`"`pagesize'"') == "custom" local pagesize custom
	if "`viewer'" != "" local tr Viewer2pdf
	else                local tr smcl2pdf
	local pageset pagesize `pagesize'
	if "`pagesize'" == "custom" {
		local pageset `pageset' pagewidth `pagewidth' pageheight `pageheight'
	}
	local pageset `pageset' lmargin `lmargin' rmargin `rmargin' tmargin `tmargin' bmargin `bmargin'

	// ---- resolve each source to a help file -------------------------------
	local files
	local n 0
	local rest `"`sources'"'
	while `"`rest'"' != "" {
		gettoken src rest : rest
		if `"`src'"' == "" continue
		local ++n
		_help2pdf_resolve `"`src'"'
		local files `"`files' `"`r(fn)'"'"'
		if `n' == 1 local stub `"`r(stub)'"'
		if `n' == 1 local src1isfile `r(isfile)'
		if `n' == 1 local src1 `"`src'"'
		di as txt `"  source `n': "' as res `"`src'"' as txt " -> " as res `"`r(fn)'"'
	}
	if `n' == 0 {
		di as err "no sources specified"
		exit 198
	}

	// ---- target file -------------------------------------------------------
	if `"`using'"' == "" local using `"`stub'.pdf"'
	else if lower(substr(`"`using'"', -4, .)) != ".pdf" local using `"`using'.pdf"'
	if "`replace'" == "" confirm new file `"`using'"'

	// ---- build the SMCL that is translated ---------------------------------
	// Viewer route: a Viewer page is closed on its own with
	//     window manage close viewer "<command that opened the page>"
	// so it is opened with a known command: "help <name>" for a single
	// command name, else "view <combined file>".
	// smcl2pdf route: always the combined file (INCLUDE lines expanded).
	local erasetmp 0
	local opencmd
	if "`viewer'" != "" & `n' == 1 & !`src1isfile' & `"`keepsmcl'"' == "" {
		local opencmd `"help `src1'"'
	}
	else {
		if `"`keepsmcl'"' != "" local smclfile `"`keepsmcl'"'
		else {
			tempfile base
			// the extension decides how the file is rendered
			local smclfile `"`base'.sthlp"'
			local erasetmp 1
		}
		_help2pdf_concat `"`smclfile'"' `n' "`noseparator'" "`pagebreak'" `files'
		if "`viewer'" != "" {
			if strpos(`"`smclfile'"', " ") local opencmd `"view "`smclfile'""'
			else                           local opencmd `"view `smclfile'"'
		}
	}

	// ---- store page settings, translate, restore ---------------------------
	_help2pdf_pagequery `tr'
	local restore pagesize custom pagewidth `r(pagewidth)' pageheight `r(pageheight)' ///
		pagesize `r(pagesize)' lmargin `r(lmargin)' rmargin `r(rmargin)'        ///
		tmargin `r(tmargin)' bmargin `r(bmargin)'
	capture noisily {
		_help2pdf_tset `tr' `pageset'
		if "`viewer'" != "" {
			`opencmd'
			translate @Viewer `"`using'"', translator(Viewer2pdf) ///
				`logo' `header' `fontsize' `options' `replace'
		}
		else {
			translate `"`smclfile'"' `"`using'"', translator(smcl2pdf) ///
				`logo' `header' `fontsize' `options' `replace'
		}
	}
	local rc = _rc
	capture _help2pdf_tset `tr' `restore'
	if _rc di as err "(note: could not restore all stored `tr' settings; see translator query `tr')"
	if "`viewer'" != "" & "`keepviewer'" == "" {
		capture window manage close viewer `"`opencmd'"'
	}
	if `erasetmp' capture erase `"`smclfile'"'
	if `rc' exit `rc'

	di as txt `"  pdf written to "' as res `"`using'"'
end


// Set translator settings: _help2pdf_tset <translator> <setting value ...>
// Settings with an empty value are skipped.
program define _help2pdf_tset
	gettoken tr 0 : 0
	while `"`0'"' != "" {
		gettoken k 0 : 0
		gettoken v 0 : 0
		if `"`v'"' != "" quietly translator set `tr' `k' `v'
	}
end


// Read the stored page settings of a translator from "translator query"
// output. Returns r(pagesize pagewidth pageheight lmargin rmargin tmargin
// bmargin) (empty if not found).
program define _help2pdf_pagequery, rclass
	args tr
	local keys pagesize pagewidth pageheight lmargin rmargin tmargin bmargin
	tempfile base
	local q `"`base'.log"'
	tempname lg fh
	quietly log using `"`q'"', text replace name(`lg')
	noisily translator query `tr'
	quietly log close `lg'
	file open `fh' using `"`q'"', read text
	file read `fh' line
	while r(eof) == 0 {
		foreach k of local keys {
			if ustrregexm(`"`macval(line)'"', "(^|\s)`k'\s+\|\s+(\S+)") {
				local `k' = ustrregexs(2)
			}
		}
		file read `fh' line
	}
	file close `fh'
	capture erase `"`q'"'
	foreach k of local keys {
		return local `k' `"``k''"'
	}
end


// Resolve a command name or a path to an existing help file.
// Returns r(fn) (full path) and r(stub) (basename without extension).
program define _help2pdf_resolve, rclass
	args src

	local ext = lower(substr(`"`src'"', strrpos(`"`src'"', "."), .))
	if strpos(`"`src'"', ".") == 0 local ext ""
	local isfile = inlist(`"`ext'"', ".sthlp", ".hlp", ".smcl", ".ihlp", ".txt") ///
		| strpos(`"`src'"', "/") | strpos(`"`src'"', "\")

	if `isfile' {
		capture confirm file `"`src'"'
		if _rc {
			di as err `"help file `src' not found"'
			exit 601
		}
		local fn `"`src'"'
	}
	else {
		capture findfile `"`src'.sthlp"'
		if _rc capture findfile `"`src'.hlp"'
		if _rc {
			di as err `"help file for {bf:`src'} not found"'
			di as err "{p 4 4 2}Specify the full command name (abbreviations and"
			di as err "help aliases are not resolved) or the path of the help file.{p_end}"
			exit 111
		}
		local fn `"`r(fn)'"'
	}

	mata: st_local("stub", pathrmsuffix(pathbasename(st_local("fn"))))
	return local fn     `"`fn'"'
	return local isfile = (`isfile' > 0)
	return local stub `"`stub'"'
end


// Concatenate several help files into one SMCL file.
// args: target n noseparator pagebreak file1 ... fileN
program define _help2pdf_concat
	gettoken target 0 : 0
	gettoken n      0 : 0
	gettoken nosep  0 : 0
	gettoken pgbrk  0 : 0

	tempname out
	// "file open ..., replace" prints "(file ... not found)" for a new file
	capture erase `"`target'"'
	file open `out' using `"`target'"', write text
	file write `out' "{smcl}" _n

	forvalues i = 1/`n' {
		gettoken f 0 : 0
		if `i' > 1 & "`pgbrk'" != "" {
			// undocumented SMCL tag (Statalist, A. Riley 2006); a blank line
			// before it ends any open paragraph ({p_end} outside a paragraph
			// is printed literally)
			file write `out' _n "{newpage}" _n
		}
		else if `i' > 1 & "`nosep'" == "" {
			file write `out' _n "{hline}" _n _n
		}
		_help2pdf_copy `out' `"`f'"' 0
	}
	file close `out'
end


// Copy one help file into the open file handle <out>, dropping a leading
// {smcl} line and expanding "INCLUDE help <name>" lines with <name>.ihlp
// (the Viewer expands them for "help", but not for "view <file>").
// args: out file depth
program define _help2pdf_copy
	args out f depth

	if `depth' > 10 {
		di as err "INCLUDE nested more than 10 levels deep in `f'"
		exit 459
	}
	tempname in
	file open `in' using `"`f'"', read text
	file read `in' line
	local first 1
	local issmcl 0
	while r(eof) == 0 {
		if `first' {
			local first 0
			if strtrim(`"`macval(line)'"') == "{smcl}" {
				local issmcl 1
				file read `in' line
				continue
			}
			// plain-text (old .hlp) file: render as-is
			if `depth' == 0 file write `out' "{asis}" _n
			else local issmcl 1
		}
		if ustrregexm(`"`macval(line)'"', "^\s*INCLUDE\s+help\s+(\S+)\s*$") {
			local inc = ustrregexs(1)
			capture findfile `"`inc'.ihlp"'
			if _rc capture findfile `"`inc'.sthlp"'
			if _rc {
				di as txt `"  (note: INCLUDE help `inc' not found, line kept)"'
				file write `out' `"`macval(line)'"' _n
			}
			else {
				local incfn `"`r(fn)'"'
				_help2pdf_copy `out' `"`incfn'"' `=`depth'+1'
			}
		}
		else file write `out' `"`macval(line)'"' _n
		file read `in' line
	}
	if !`issmcl' file write `out' "{smcl}" _n
	file close `in'
end
