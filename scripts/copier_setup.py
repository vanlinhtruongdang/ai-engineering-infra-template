"""Tailor a generated project to its name, selected stacks, and clean history. Run by copier.yml."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ALL_STACKS = (
    "postgres",
    "redis",
    "seaweedfs",
    "qdrant",
    "rabbitmq",
    "neo4j",
    "langfuse",
)

# Langfuse v3 requires PostgreSQL, Redis, and S3-compatible storage (SeaweedFS).
STACK_DEPENDENCIES: dict[str, tuple[str, ...]] = {
    "langfuse": ("postgres", "redis", "seaweedfs"),
}


def resolve_stacks(raw_stacks: str) -> set[str]:
    selected = {item.strip() for item in raw_stacks.split(",") if item.strip()}
    unknown = selected - set(ALL_STACKS)
    if unknown:
        raise ValueError(f"Unknown stack(s): {', '.join(sorted(unknown))}")
    if not selected:
        raise ValueError("At least one stack must be selected.")

    resolved = set(selected)
    for stack in list(selected):
        deps = STACK_DEPENDENCIES.get(stack, ())
        missing = [dep for dep in deps if dep not in resolved]
        if missing:
            print(
                f"Note: '{stack}' requires {', '.join(missing)}; adding automatically.",
                file=sys.stderr,
            )
            resolved.update(missing)
    return resolved


def strip_marked_blocks(text: str, active_stacks: set[str]) -> str:
    # Remove template-only sections (only full-line comment markers).
    if "template-only:start" in text:
        text = re.sub(
            r"^[ \t]*(?:#|<!--)\s*template-only:start\s*(?:-->)?[ \t]*\n"
            r".*?"
            r"^[ \t]*(?:#|<!--)\s*template-only:end\s*(?:-->)?[ \t]*\n?",
            "",
            text,
            flags=re.DOTALL | re.MULTILINE,
        )

    if "stack:" in text:
        for stack in ALL_STACKS:
            if f"stack:{stack}" not in text:
                continue
            if stack not in active_stacks:
                # Remove entire block (YAML/env comment or HTML comment) for unselected stacks.
                text = re.sub(
                    rf"[^\n]*(?:#|<!--)\s*stack:{stack}:start\b.*?(?:#|<!--)\s*stack:{stack}:end[^\n]*\n?",
                    "",
                    text,
                    flags=re.DOTALL,
                )
                # Remove single-line inline-marked entries (used inside GFM tables).
                text = re.sub(
                    rf"^[^\n]*<!--\s*stack:{stack}\s*-->[^\n]*\n?",
                    "",
                    text,
                    flags=re.MULTILINE,
                )
            else:
                # Keep block content, remove only marker lines and inline comments.
                text = re.sub(
                    rf"^[ \t]*(?:#|<!--)\s*stack:{stack}:(?:start|end)\s*(?:-->)?[ \t]*\n",
                    "",
                    text,
                    flags=re.MULTILINE,
                )
                text = re.sub(
                    rf"[ \t]*<!--\s*stack:{stack}\s*-->",
                    "",
                    text,
                )

    # Collapse 3+ consecutive newlines created by removing blocks.
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text


def _is_owned_unchanged_file(path: Path, source: Path, root: Path) -> bool:
    if path.is_symlink() or not path.is_file() or not source.is_file():
        return False
    # Reject any path traversing a symlinked ancestor outside the destination root.
    for parent in path.parents:
        if parent == Path("."):
            break
        if parent.is_symlink():
            return False
    return path.resolve().is_relative_to(root) and path.read_bytes() == source.read_bytes()


def remove_unselected_files(template: Path, active_stacks: set[str]) -> None:
    root = Path.cwd().resolve()
    for stack in ALL_STACKS:
        if stack in active_stacks:
            continue
        rel_path = Path("stacks") / f"compose.{stack}.yml"
        if _is_owned_unchanged_file(rel_path, template / rel_path, root):
            rel_path.unlink()

        init_root = Path("init")
        init_dir = init_root / stack
        template_init_dir = template / init_dir
        if (
            not init_root.is_symlink()
            and not init_dir.is_symlink()
            and init_dir.is_dir()
            and template_init_dir.is_dir()
        ):
            for source_file in template_init_dir.rglob("*"):
                if not source_file.is_file():
                    continue
                target_file = init_dir / source_file.relative_to(template_init_dir)
                if _is_owned_unchanged_file(target_file, source_file, root):
                    target_file.unlink()
            if not any(init_dir.iterdir()):
                init_dir.rmdir()

    init_root = Path("init")
    if not init_root.is_symlink() and init_root.is_dir() and not any(init_root.iterdir()):
        init_root.rmdir()


def main(
    template: Path,
    name: str,
    slug: str,
    description: str,
    author: str,
    owner: str,
    raw_stacks: str,
) -> None:
    active_stacks = resolve_stacks(raw_stacks)
    remove_unselected_files(template, active_stacks)

    root = Path.cwd().resolve()
    for source in template.rglob("*"):
        path = source.relative_to(template)
        if path.parts[0] in {".git", "assets"} or path.name == "LICENSE" or not path.is_file():
            continue
        # Skip files removed as unselected stacks, symlinks, or files the user kept/customized.
        if not _is_owned_unchanged_file(path, source, root):
            continue
        try:
            original = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue

        text = strip_marked_blocks(original, active_stacks)

        # If SeaweedFS is selected without Langfuse, omit the langfuse bucket default.
        if "seaweedfs" in active_stacks and "langfuse" not in active_stacks:
            text = text.replace("app-data,langfuse", "app-data")

        match path.as_posix():
            case "CHANGELOG.md":
                text = ""
            case ".cz.toml":
                text = replace(text, r'^version = ".*"', 'version = "0.0.0"')
            case "README.md":
                body = text[text.index("\n## ") :]
                text = f"# {name}\n\n{description}\n{body}"
            case ".github/CODEOWNERS":
                text = replace(text, r"^\* @.*", f"* @{owner}")

        text = (
            text.replace("Infra Template Maintainers", author)
            .replace("Infra Template", name)
            .replace("infra_template", slug.replace("-", "_"))
            .replace("infra-template", slug)
        )

        if text != original:
            path.write_text(text, encoding="utf-8")


def replace(text: str, pattern: str, value: str) -> str:
    """Replace exactly one match so unexpected template drift fails loudly."""
    updated, count = re.subn(pattern, lambda _: value, text, flags=re.MULTILINE)
    if count != 1:
        raise ValueError(f"Expected one match for {pattern!r}, found {count}")
    return updated


if __name__ == "__main__":
    main(Path(sys.argv[1]), *sys.argv[2:])
