# Dracula Pro, on the terminal background.

declare-option -hidden str bg       'rgb:22212C'
declare-option -hidden str bg_light 'rgb:1E1D27'
declare-option -hidden str select   'rgb:454158'
declare-option -hidden str comment  'rgb:7970A9'
declare-option -hidden str fg       'rgb:F8F8F2'
declare-option -hidden str cyan     'rgb:80FFEA'
declare-option -hidden str green    'rgb:8AFF80'
declare-option -hidden str orange   'rgb:FFCA80'
declare-option -hidden str pink     'rgb:FF80BF'
declare-option -hidden str purple   'rgb:9580FF'
declare-option -hidden str red      'rgb:FF9580'
declare-option -hidden str yellow   'rgb:FFFF80'

# Code
set-face global value         "%opt{purple}"
set-face global type          "%opt{cyan}+i"
set-face global variable      "%opt{fg}"
set-face global module        "%opt{cyan}"
set-face global function      "%opt{green}"
set-face global string        "%opt{yellow}"
set-face global keyword       "%opt{pink}"
set-face global operator      "%opt{pink}"
set-face global attribute     "%opt{green}+i"
set-face global comment       "%opt{comment}+i"
set-face global documentation "%opt{comment}+i"
set-face global meta          "%opt{pink}"
set-face global builtin       "%opt{cyan}+i"

# Markup
set-face global title  "%opt{purple}+b"
set-face global header "%opt{purple}+b"
set-face global mono   "%opt{green}"
set-face global block  "%opt{orange}"
set-face global link   "%opt{cyan}+u"
set-face global bullet "%opt{pink}"
set-face global list   "%opt{fg}"

# Editor
set-face global Default            "%opt{fg},default"
set-face global PrimarySelection   "default,%opt{select}+g"
set-face global SecondarySelection "default,%opt{bg_light}+g"
set-face global PrimaryCursor      "%opt{bg},%opt{fg}+fg"
set-face global SecondaryCursor    "%opt{bg},%opt{comment}+fg"
set-face global PrimaryCursorEol   "%opt{bg},%opt{pink}+fg"
set-face global SecondaryCursorEol "%opt{bg},%opt{comment}+fg"
set-face global MatchingChar       "default,%opt{select}+b"
set-face global Whitespace         "%opt{select}+f"
set-face global WrapMarker         "%opt{select}"
set-face global LineNumbers        "%opt{select}"
set-face global LineNumberCursor   "%opt{comment}"
set-face global LineNumbersWrapped "%opt{select}"
# The lines after the end of the buffer. kakoune.nix hides the ~.
set-face global BufferPadding      "%opt{comment},default"

# Menus and info boxes
set-face global MenuForeground    "%opt{bg},%opt{purple}"
set-face global MenuBackground    "%opt{fg},%opt{bg_light}"
set-face global MenuInfo          "%opt{comment}"
set-face global Information       "%opt{fg},%opt{bg_light}"
set-face global InlineInformation "%opt{fg},%opt{bg_light}"
set-face global Error             "%opt{red}"

# Status line: no bar, the same background as the text.
set-face global StatusLine      "%opt{comment},default"
set-face global StatusLineMode  "%opt{pink}+b"
set-face global StatusLineInfo  "%opt{purple}"
set-face global StatusLineValue "%opt{green}"
set-face global StatusCursor    "%opt{bg},%opt{fg}"
set-face global Prompt          "%opt{purple}+b"

# Markdown extras (kakoune.nix): markup characters, #tags and task boxes
set-face global MarkdownMarker   "%opt{select}"
set-face global MarkdownTag      "%opt{purple}"
set-face global MarkdownTaskOpen "%opt{yellow}"
set-face global MarkdownTaskDone "%opt{green}"
set-face global MarkdownDone     "%opt{comment}"

# LSP diagnostics
set-face global DiagnosticError   "%opt{red}+u"
set-face global DiagnosticWarning "%opt{orange}+u"
set-face global DiagnosticInfo    "%opt{cyan}"
set-face global DiagnosticHint    "%opt{comment}"
