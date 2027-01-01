#!/usr/bin/env python3
"""Writes builder/api.blood and sal/api.blood: only the calls we make to hero_builder and to hero_system_sal, from
what `oschema` makes of their schemas in ../hero_rust_builder and ../hero_system_sal. `make clients` runs it.
A call or a type that is gone stops it."""
import re, shutil, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
CODE = HERE.parent
OSCHEMA = CODE / "blood_oschema/target/bin/oschema"
CLIENTS = {
    "builder": ("hero_rust_builder/services/hero_builder/oschemas", "hero_builder", {
        "build": ["build_repo", "build_result", "build_cancel", "build_log_read"],
        "system": ["system_status_brief"],
    }),
    "sal": ("hero_system_sal/services/hero_system_sal/oschemas", "hero_system_sal", {
        "container": ["container_run", "container_run_result", "container_exec", "container_exec_result", "container_remove", "container_list"],
        "op": ["op_get"],
    }),
    "router": ("hero_router/services/hero_router/oschemas", "hero_router", {
        "droppool": ["pool_info", "member_view_list", "member_list_full", "member_set", "member_delete", "drop_locate", "drop_delete", "drop_get", "local_drop_get", "drop_read", "drop_add_file", "drop_write"],
    }),
    # What only blood_builder has. Its other calls are those of hero_builder.
    "own_builder": ("blood_builder/services/hero_builder/oschemas", "blood_builder", {
        "setup": ["setup_check", "setup_install", "blood_list", "blood_install", "blood_remove", "own_file_read"],
    }),
}


def main():
    for package, (schemas, service, domains) in CLIENTS.items():
        made = HERE / "target/clients" / package
        shutil.rmtree(made, ignore_errors=True)
        made.mkdir(parents=True)
        subprocess.run([OSCHEMA, "gen", CODE / schemas, service, made, package], check=True, stdout=subprocess.DEVNULL)
        text = {f.name[:-len("_api.blood")]: f.read_text() for f in (made / "gen").glob("*_api.blood")}
        known = {(d, m[3]): m[0] for d, t in text.items()
                 for m in re.finditer(r"((?:^///.*\n|^@.*\n)*)^pub (struct|enum) (\w+) \{\n(?:.*\n)*?^\}\n", t, re.M)}
        types, traits, ids = {}, [], []
        for domain, calls in domains.items():
            body = text[domain][text[domain].index("pub service "):]
            lines, asked = [], []
            for call in calls:
                m = re.search(rf"(    @rpcbin\.Op\(.*\n)?    fn {call}\(.*\n", body)
                if not m: sys.exit(f"clients: {service}.{domain} has no {call} any more")
                lines.append(m[0])
                asked.append((domain, m[0].split(f"fn {call}")[1]))
                ids.append((domain, call, re.search(rf"^// ([0-9a-f]+) {call}$", text[domain], re.M)[1]))
            while asked:
                d, said = asked.pop()
                for other, name in re.findall(rf"(?:{package}\.(\w+)\.)?\b([A-Z]\w+)", re.sub(r"^\s*///.*$", "", said, flags=re.M)):
                    key = (other or d, name)
                    if key in known and key not in types:
                        types[key] = known[key]
                        asked.append((key[0], known[key]))
            traits.append(f'@derive(rpcbin.Api)\n@rpcbin.Api(domain: "{domain}")\npub shareable service {domain.capitalize()}Calls {{\n{"".join(lines)}}}\n')
        names = [n for _, n in types]
        twice = {n for n in names if names.count(n) > 1}
        if twice: sys.exit(f"clients: two domains of {service} have a type {twice}")
        out = [f"/// The calls to {service} that we make. Written by `scripts/clients.py`. Do not edit: it is written again.", f"namespace {package}", ""]
        for key in sorted(types):
            t = re.sub(rf"\b{package}\.\w+\.(?=[A-Z])", "", types[key])
            # They are only sent, never stored.
            t = re.sub(r"store\.Obin, |, store\.Obin\b", "", re.sub(r"@store\.Obin\([^)]*\) ?", "", t))
            # Only flags in it: then the linter wants it to say that it copies.
            if re.search(r"pub struct \w+ \{(\s*(///.*|pub \w+: bool( = \w+)?,))+\s*\}", t) and "Copy" not in t: t = t.replace("@derive(", "@derive(std.Copy, ", 1)
            out.append(t)
        out += [re.sub(rf"\b{package}\.\w+\.(?=[A-Z])", "", t) for t in traits]
        out.append(f"/// What each call is known by at a service named `{service}`: a test holds ours against it.")
        out.append(f"pub const IDS: [(str, str, str); {len(ids)}] = [" + ", ".join(f'("{a}", "{b}", "{c}")' for a, b, c in ids) + "]")
        (HERE / package / "api.blood").write_text("\n".join(out) + "\n")
        print(f"{package}/api.blood: {len(ids)} calls, {len(types)} types")


main()
