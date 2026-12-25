# Control Flow

## Rules

- Prefer guard clauses and early returns over nested `if`/`else`. Do not write `else` after `return`, `throw`, `break`, or `continue`.
- Use `switch` expressions for simple value-based decisions and `switch` statements for multi-branch operations.
- Avoid nested ternaries.
- Use `foreach` for straightforward iteration; use LINQ only when it is clearer and side-effect free. Do not use LINQ for operations with side effects.
- Do not use exceptions for expected outcomes. Never swallow exceptions or leave `catch` blocks empty.

## Examples

### Bad

```csharp
if (id > 0)
{
  var item = await _service.GetAsync(id, cancellationToken);
  if (item is not null)
  {
    return Ok(item);
  }
  else
  {
    return NotFound();
  }
}
else
{
  return BadRequest();
}
```

### Good

```csharp
if (id <= 0)
{
  return BadRequest();
}

var item = await _service.GetAsync(id, cancellationToken);
if (item is null)
{
  return NotFound();
}

return Ok(item);
```

## Related Documentation

- [Documentation index](README.md)
- [Code Style](CODE_STYLE.md)
- [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md)
