---
name: ast-grep
description: Structural code search, refactoring, and linting for Java/Spring Boot using ast-grep (sg). Use when searching for code patterns, automating refactors, writing custom lint rules, or migrating APIs across a codebase.
---

# ast-grep Skill

ast-grep (`sg`) searches and transforms code using AST patterns instead of text. It understands syntax, so `$A.equals($B)` matches any `.equals()` call regardless of whitespace or variable names.

## When to Use
- "find all usages of X" / "where is pattern Y used"
- "refactor X to Y across the codebase"
- "write a lint rule for Z"
- Migrating deprecated APIs to new ones
- Auditing Spring Boot annotation usage

---

## Installation

```bash
# Windows (scoop)
scoop install ast-grep

# macOS/Linux (homebrew)
brew install ast-grep

# Cargo
cargo install ast-grep

# Verify
sg --version
```

---

## Pattern Syntax

| Syntax | Meaning | Example |
|--------|---------|---------|
| `$VAR` | Single AST node (any) | `$OBJ.equals($ARG)` |
| `$$$` | Multiple nodes (variadic) | `foo($$$)` |
| `$_` | Wildcard (unnamed, single) | `new $_()` |
| Literal | Exact match | `System.out.println` |

---

## Basic Usage

```bash
# Search in current directory
sg --lang java '$A.equals($B)'

# Search in specific directory
sg --lang java '$A.equals($B)' src/

# Show surrounding context (-C lines)
sg --lang java -C 2 '@Transactional'

# Count matches
sg --lang java --count '$A.equals($B)'
```

---

## Common Java Patterns

### Null-Risk Patterns

```bash
# Chained calls that risk NPE
sg --lang java '$A.get$_().$_($$$)'

# Optional.get() without isPresent (anti-pattern)
sg --lang java '$OPT.get()'

# String concatenation in log (performance anti-pattern)
sg --lang java 'log.$LEVEL("$$$" + $VAR)'
```

### Resource Management

```bash
# Manual close() calls that should use try-with-resources
sg --lang java '$RESOURCE.close()'

# Streams not in try-with-resources
sg --lang java 'new FileInputStream($PATH)'
```

### Exception Handling

```bash
# Empty catch blocks
sg --lang java 'catch ($E) { }'

# Swallowed exceptions (catch without logging or rethrow)
sg --lang java 'catch ($E $EX) { }'
```

---

## Spring Boot Patterns

### Finding Annotation Usage

```bash
# All @Service classes
sg --lang java '@Service' src/

# All @Transactional methods
sg --lang java '@Transactional' src/

# Controllers without @RequestMapping versioning
sg --lang java '@RestController' src/

# Missing @Valid on request body parameters
sg --lang java '@RequestBody $TYPE $PARAM'
```

### Repository / JPA Patterns

```bash
# findAll() calls that should be paginated
sg --lang java '$REPO.findAll()'

# Native queries (review for SQL injection)
sg --lang java '@Query(nativeQuery = true, $$$)'

# Missing @Transactional on multi-step writes
sg --lang java '$REPO.save($$$); $REPO2.save($$$)'
```

### Security Patterns

```bash
# Hardcoded credentials
sg --lang java '"password"'

# Disabled CSRF (review context)
sg --lang java '.csrf().disable()'

# permitAll on specific endpoints
sg --lang java '.permitAll()'
```

---

## Rewriting Code

### Replace Deprecated API

```bash
# Rewrite: replace StringUtils.isEmpty with str.isEmpty()
sg --lang java -r '$STR.isEmpty()' 'StringUtils.isEmpty($STR)' src/

# Dry-run first (preview changes)
sg --lang java --dry-run -r '$STR.isEmpty()' 'StringUtils.isEmpty($STR)' src/
```

### Migrate assertEquals to assertThat

```bash
sg --lang java \
  -r 'assertThat($ACTUAL).isEqualTo($EXPECTED)' \
  'assertEquals($EXPECTED, $ACTUAL)' \
  src/test/
```

### Add Missing Null Checks

```bash
# Find, then manually apply Optional wrapping
sg --lang java '$REPO.findById($ID).get()' src/
```

---

## Custom Lint Rules (YAML)

Create `rules/` directory with rule files:

```yaml
# rules/no-findall-without-page.yml
id: no-findall-without-page
language: Java
rule:
  pattern: $REPO.findAll()
message: "Use paginated findAll(Pageable) to avoid loading all rows"
severity: warning
```

```yaml
# rules/require-transactional-on-multi-save.yml
id: require-logger-on-exception
language: Java
rule:
  pattern: |
    catch ($E $EX) {
      throw $$$;
    }
message: "Log the exception before rethrowing to preserve stack trace context"
severity: error
```

Run rules:

```bash
# Scan with all rules in directory
sg scan --rule rules/ src/

# Scan with specific rule file
sg scan --rule rules/no-findall-without-page.yml src/
```

---

## CI Integration

Add to `.circleci/config.yml`:

```yaml
- run:
    name: ast-grep lint
    command: sg scan --rule .claude/skills/ast-grep/rules/ src/ --error-on-warning
```

---

## Output Tips

```bash
# JSON output for scripting
sg --lang java --json '$A.equals($B)' src/

# Only file paths (like grep -l)
sg --lang java --files-with-matches '$A.equals($B)' src/

# Quiet (exit code only, useful in CI)
sg --lang java --quiet '$A.equals($B)' src/ && echo "no matches"
```

---

## Quick Reference

| Task | Command |
|------|---------|
| Search pattern | `sg --lang java 'PATTERN' src/` |
| Rewrite pattern | `sg --lang java -r 'NEW' 'OLD' src/` |
| Dry-run rewrite | `sg --lang java --dry-run -r 'NEW' 'OLD' src/` |
| Run lint rules | `sg scan --rule rules/ src/` |
| JSON output | `sg --lang java --json 'PATTERN' src/` |
| Count matches | `sg --lang java --count 'PATTERN' src/` |