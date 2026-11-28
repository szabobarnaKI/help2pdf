*! version 0.1.9  28nov2026
*! help2pdf: translate one or more Stata help files to a single PDF via the Viewer
program define help2pdf
	version 15

	syntax anything(name=sources id="command name or help file") [using/] ///
		[, REPLACE LOGO(passthru) HEADER(passthru) FONTSIZE(passthru)     ///
		   pagesize(string) pagewidth(real 6.125) pageheight(real 8.75)   ///
		   lmargin(passthru) rmargin(passthru)                            ///
		   tmargin(passthru) bmargin(passthru)                            ///
		   NOSEParator PAGEbreak KEEPsmcl(string) KEEPVIEWer * ]

	// ---- defaults for Viewer2pdf; user-specified values override ---------
	if `"`logo'"'     == "" local logo     "logo(off)"
	if `"`header'"'   == "" local header   "header(off)"
	if `"`fontsize'"' == "" local fontsize "fontsize(8)"
	// page of the Stata PDF manuals: 6.125 x 8.75 in (441 x 630 pt).
	// Side margins of 3/8 in leave 5.375 in = 387 pt, enough for the
	// 80-column lines of help files at fontsize(8) (80 x 4.8 pt = 384 pt).
	// A named pagesize() (letter, A4, ...) switches off the custom size.
	// translate does not take pagewidth()/pageheight() as options
	// ("option pagewidth() not allowed", Stata 19), so for a custom page the
	// size is stored with "translator set" and restored afterwards.
	if `"`pagesize'"' == "" local pagesize custom
	local custom = lower(`"`pagesize'"') == "custom"
	if `custom' local pagesize ""
	else        local pagesize `"pagesize(`pagesize')"'
	local page `"`pagesize' `lmargin' `rmargin' `tmargin' `bmargin'"'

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

	// ---- build what goes into the Viewer ----------------------------------
	// A Viewer page can be closed on its own with
	//     window manage close viewer "<command that opened the page>"
	// e.g. "help docx" (tested on Stata 19). So the page is opened with a
	// command whose text we know:
	//   - a single command name:  help <name>
	//   - everything else:        view <combined temp file>
	local erasetmp 0
	if `n' == 1 & !`src1isfile' & `"`keepsmcl'"' == "" {
		local opencmd `"help `src1'"'
	}
	else {
		if `"`keepsmcl'"' != "" local smclfile `"`keepsmcl'"'
		else {
			tempfile base
			// the Viewer decides how to render based on the extension
			local smclfile `"`base'.sthlp"'
			local erasetmp 1
		}
		_help2pdf_concat `"`smclfile'"' `n' "`noseparator'" "`pagebreak'" `files'
		if strpos(`"`smclfile'"', " ") local opencmd `"view "`smclfile'""'
		else                           local opencmd `"view `smclfile'"'
	}

	// ---- open in Viewer, translate, close that page -----------------------
	if `custom' {
		_help2pdf_pagequery
		local old_ps `"`r(pagesize)'"'
		local old_pw `"`r(pagewidth)'"'
		local old_ph `"`r(pageheight)'"'
	}
	capture noisily {
		if `custom' {
			quietly translator set Viewer2pdf pagesize custom
			quietly translator set Viewer2pdf pagewidth `pagewidth'
			quietly translator set Viewer2pdf pageheight `pageheight'
		}
		`opencmd'
		translate @Viewer `"`using'"', translator(Viewer2pdf) ///
			`logo' `header' `fontsize' `page' `options' `replace'
	}
	local rc = _rc
	if `custom' {
		// restore the user's stored translator settings
		if `"`old_pw'"' != "" capture translator set Viewer2pdf pagewidth `old_pw'
		if `"`old_ph'"' != "" capture translator set Viewer2pdf pageheight `old_ph'
		if `"`old_ps'"' != "" capture translator set Viewer2pdf pagesize `old_ps'
	}
	if "`keepviewer'" == "" {
		capture window manage close viewer `"`opencmd'"'
	}
	if `erasetmp' capture erase `"`smclfile'"'
	if `rc' exit `rc'

	di as txt `"  pdf written to "' as res `"`using'"'
end


// Read the stored Viewer2pdf page settings from "translator query" output.
// Returns r(pagesize), r(pagewidth), r(pageheight) (empty if not found).
program define _help2pdf_pagequery, rclass
	tempfile base
	local q `"`base'.log"'
	tempname lg fh
	quietly log using `"`q'"', text replace name(`lg')
	noisily translator query Viewer2pdf
	quietly log close `lg'
	file open `fh' using `"`q'"', read text
	file read `fh' line
	while r(eof) == 0 {
		foreach k in pagesize pagewidth pageheight {
			if ustrregexm(`"`macval(line)'"', "(^|\s)`k'\s+\|\s+(\S+)") {
				local `k' = ustrregexs(2)
			}
		}
		file read `fh' line
	}
	file close `fh'
	capture erase `"`q'"'
	return local pagesize   `"`pagesize'"'
	return local pagewidth  `"`pagewidth'"'
	return local pageheight `"`pageheight'"'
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
