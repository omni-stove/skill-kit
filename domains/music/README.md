# music

Skills for producing music: checking an exported mix before it goes out.
Set a repo up with `skill-kit music sync`, then run `init`.

## Flow

```mermaid
flowchart TD
  export[export the mix<br/>and the kick and bass stems] --> check[mix-check<br/>against reference tracks]
  check -- "fix" --> mixfix[change the mix in the DAW]
  mixfix --> export
  check -- "fine" --> done[release]
```

## 1. Repo setup

- [init](../../shared/skills/init/README.md)
- [task](../../shared/skills/task/README.md)

## 2. Checking a mix

- [mix-check](skills/mix-check/README.md)
