# Builds one PDF per locale plus the English one-page resume into dist/ with LuaLaTeX,
# and keeps copies of the English resumes in the repository root.
#   make            everything
#   make dist/resume-en.pdf
#   make dist/richerland_resume_onepage.pdf
#   make test       loader unit test (plain Lua, no TeX needed)

LOCALES    := pt-BR en es
SRC        := src
BUILD      := build
DIST       := dist
LATEX      := lualatex
LATEXFLAGS := -interaction=nonstopmode -halt-on-error -file-line-error
LUA        := lua

SOURCES := $(wildcard $(SRC)/*.tex $(SRC)/*.cls $(SRC)/components/*.tex \
                      $(SRC)/data/*.json $(SRC)/i18n/*.json $(SRC)/i18n/*.lua)
PDFS    := $(LOCALES:%=$(DIST)/resume-%.pdf)
ONEPAGE := $(DIST)/richerland_resume_onepage.pdf

# Root copies (English): full resume and one-page resume.
ROOT_COPIES := richerland_resume.pdf richerland_onepage.pdf

.PHONY: all test clean

all: $(PDFS) $(ONEPAGE) $(ROOT_COPIES)

$(DIST)/resume-%.pdf: $(SOURCES) | $(BUILD) $(DIST)
	cd $(SRC) && $(LATEX) $(LATEXFLAGS) -output-directory=../$(BUILD) \
		-jobname=resume-$* "\def\resumelocale{$*}\input{resume.tex}"
	cp $(BUILD)/resume-$*.pdf $@

$(ONEPAGE): $(SOURCES) | $(BUILD) $(DIST)
	cd $(SRC) && $(LATEX) $(LATEXFLAGS) -output-directory=../$(BUILD) \
		-jobname=richerland_resume_onepage richerland_onepage_resume.tex
	cp $(BUILD)/richerland_resume_onepage.pdf $@

richerland_resume.pdf: $(DIST)/resume-en.pdf
	cp $< $@

richerland_onepage.pdf: $(ONEPAGE)
	cp $< $@

$(BUILD) $(DIST):
	mkdir -p $@

test:
	cd $(SRC) && $(LUA) ../tests/loader_test.lua

clean:
	rm -rf $(BUILD)
