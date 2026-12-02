% Resume layout. Content comes from i18n/loader.lua, which must be loaded and
% initialised (resume.init) before \documentclass{template}; see resume.tex.
\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{template}[2026/12/02 Multilingual resume layout]

\LoadClass[11pt,a4paper]{article}

\RequirePackage{iftex}
\RequireLuaTeX

\RequirePackage[a4paper,top=2.2cm,bottom=2.2cm,left=2.4cm,right=2.4cm]{geometry}

% Hyphenation and language-dependent typesetting; \resumebabel is set by the loader.
\edef\resume@babel{\noexpand\RequirePackage[shorthands=off,\resumebabel]{babel}}
\resume@babel

\RequirePackage{fontspec}
\IfFontExistsTF{Lato}{\setmainfont{Lato}}{\setmainfont{Latin Modern Sans}}

\RequirePackage{xcolor}
\definecolor{resumeheading}{HTML}{1F3864}
\definecolor{resumesubheading}{HTML}{2F5496}

\RequirePackage{enumitem}
\setlist[itemize]{label=\textbullet, leftmargin=1.6em, topsep=2pt, itemsep=2pt, parsep=0pt, partopsep=0pt}

\RequirePackage[hidelinks,pdfusetitle]{hyperref}

\pagestyle{empty}
\setlength{\parindent}{0pt}
\setlength{\parskip}{4pt}
\raggedbottom

% Layout primitives ----------------------------------------------------------

\newcommand{\resumename}[1]{%
  {\fontsize{20}{24}\selectfont\bfseries\color{resumeheading}#1\par}%
  \vspace{10pt}}

\newcommand{\resumesection}[1]{%
  \par\addvspace{10pt}%
  {\large\bfseries\color{resumeheading}#1\par}\nopagebreak
  \vspace{2pt}}

\newenvironment{resumejob}[2]{%
  \par\addvspace{8pt}%
  {\bfseries\color{resumesubheading}#1 -- #2\par}\nopagebreak}{\par}

\newcommand{\resumeline}[1]{#1\par}
\newcommand{\resumeparagraph}[1]{#1\par}
\newenvironment{resumebullets}{\begin{itemize}}{\end{itemize}}

% Data bindings (see i18n/loader.lua) ----------------------------------------

\newcommand{\resumetext}[1]{\directlua{resume.text("\luaescapestring{#1}")}}
\newcommand{\resumelabel}[1]{\directlua{resume.label("\luaescapestring{#1}")}}
\newcommand{\resumeparagraphs}[1]{\directlua{resume.paragraphs("\luaescapestring{#1}")}}
\newcommand{\resumelist}[2][]{\directlua{resume.bullets("\luaescapestring{#2}", "\luaescapestring{#1}")}}
\newcommand{\resumelink}[2][]{\directlua{resume.link("\luaescapestring{#2}", "\luaescapestring{#1}")}}
\newcommand{\resumeexperience}{\directlua{resume.experience()}}
