# Programming Rules

## PowerShell (.ps1) scripts

- No single-line `if` statements. Always put the body on its own lines inside braces, including `else`, and `if` used as an expression.

  ```powershell
  # Wrong
  if ($ok) { return $true }
  $x = if ($ok) { "a" } else { "b" }

  # Right
  if ($ok) {
      return $true
  }

  if ($ok) {
      $x = "a"
  }
  else {
      $x = "b"
  }
  ```

## Git commit messages

- Don't hard-wrap lines. The subject is one line, and each body paragraph or bullet stays on a single line, however long.
