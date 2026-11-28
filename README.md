# help2pdf: Stata help files to one PDF

`help2pdf` writes the help of one or more Stata commands or help files to a single PDF.
It runs `translate <helpfile> target.pdf, translator(smcl2pdf)` with the defaults
`logo(off) header(off) fontsize(8)` on the 6.125 x 8.75 in page of the Stata PDF manuals
(margins 0.375 in left/right, 0.5 in top/bottom); paragraphs wrap at the page width.
Option `viewer` instead opens the help in the Viewer and uses `translate @Viewer ..., translator(Viewer2pdf)`
(this wraps at the Viewer window width). Page size and margins are set with `translator set`
and your stored settings are restored afterwards.

- Several sources end up in one PDF; `pagebreak` starts each on a new page.
- `INCLUDE help` sections are filled in, as in the Viewer.
- `pagesize(A4)`, `lmargin()`, `fontsize()`, ... override the defaults; other translator options are passed on.
- With `viewer`, the Viewer page it opens is closed again (`keepviewer` leaves it open); your other Viewer pages stay.

Requires Stata 15 or later (option `viewer` needs the GUI); tested on Stata 19 for Windows.

## Install

From a public GitHub repository:

```stata
net install help2pdf, from("https://raw.githubusercontent.com/szabobarnaKI/help2pdf/main/") replace
```

From a local folder holding `help2pdf.pkg`, `stata.toc`, `help2pdf.ado`, `help2pdf.sthlp`:

```stata
net install help2pdf, from("C:/path/to/folder") replace
```

Or by hand: copy `help2pdf.ado` and `help2pdf.sthlp` into your PERSONAL ado folder (type `sysdir` in Stata).

## Usage

```stata
help2pdf regress
help2pdf regress logit probit using models.pdf, replace pagebreak
help2pdf "C:/ado/personal/mycmd.sthlp" summarize using docs, fontsize(9) pagesize(A4)
```

| Option | Meaning |
|---|---|
| `using file` | target PDF; default `<first source>.pdf`; `.pdf` added if missing |
| `replace` | overwrite an existing PDF |
| `logo()`, `header()`, `fontsize()` | translator settings; defaults `off`, `off`, `8` |
| `pagesize()`, `pagewidth()`, `pageheight()` | page; default `custom`, 6.125 x 8.75 in (Stata manuals) |
| `lmargin()`, `rmargin()`, `tmargin()`, `bmargin()` | margins in inches; defaults 0.375, 0.375, 0.5, 0.5 |
| `viewer` | use the Viewer and `Viewer2pdf` instead of `smcl2pdf` |
| `pagebreak` | start each source on a new page |
| `noseparator` | no line between sources |
| `keepsmcl(file)` | keep the combined SMCL file |
| `keepviewer` | with `viewer`: leave the Viewer page open |

Command names must be given in full (`regress`, not `reg`).

## Author

Barna Szabó-Söderberg, Karolinska Institutet. Developed using substantial work from Claude AI (Anthropic), with human supervision.
