# DFUnitTestBuilder

Finds the DataFlex code that most needs a unit test, and writes the DFUnit test stubs for it.

> **Work in progress.** Nothing to download yet.

## What it will do

- Open any DataFlex workspace (`.sws`, JSON or INI format).
- Read the coverage file(s) a [DFUnit](https://github.com/NilsSve/Library-DFUnit) test program writes when it runs with `--coverage`. With no tests yet, every method counts as untested.
- Rank the methods without a test by risk - how much they decide (`If`, `Case`, loops), how long they are, and how many places call them - and say why, in plain words.
- Write a DFUnit test fixture file per source file, with a test stub for each of those methods, ready to fill in.
- For a workspace with no tests yet: write a ready test program to start from.

A Windows program, with a `/batch` mode for build servers.

## Built with

- [DFUnit](https://github.com/NilsSve/Library-DFUnit) - the DataFlex unit test framework, which records the coverage.
- DFSourceReader - reads DataFlex source: strings, comments, macro blocks and the rest (in preparation).

## Licence

To be decided.
