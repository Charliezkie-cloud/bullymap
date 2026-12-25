# Git and Maintenance

- Write descriptive commit messages, keep each commit focused on one logical change, and review the diff before committing.
- Never commit secrets, local user files (for example `backend.csproj.user`), or build output; `bin/` and `obj/` are ignored by `.gitignore`.
- Update `.gitignore` when adding new tooling or generated files.
- Do not rewrite shared Git history without explicit permission.
- Remove unused imports, dead code, and obsolete dependencies. Keep NuGet dependencies minimal and update them deliberately.
- Do not leave temporary debugging statements in production code. Avoid unrelated refactoring while implementing a requested feature.
- Keep the backend documentation updated when the API surface, pipeline, dependencies, or structure changes. Update the affected topic page and the [documentation index](README.md) when adding or moving documentation.

## Related Documentation

- [Documentation index](README.md)
- [Project Overview](PROJECT_OVERVIEW.md)
- [Project Structure](PROJECT_STRUCTURE.md)
- [Commands](COMMANDS.md)
