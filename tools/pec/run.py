#!/usr/bin/env python3

from pathlib import Path
import json
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
GODOT = "godot"
TIMEOUT_SECONDS = 600

SUITES = [
    ("GenesisSeed", "tests/test_genesis_seed.gd"),
    ("GenesisSpatial", "tests/test_genesis_spatial.gd"),
    ("GenesisTerrain", "tests/test_genesis_terrain.gd"),
    ("GenesisUnits", "tests/test_genesis_units.gd"),
    ("GenesisPhysics", "tests/test_genesis_physics.gd"),
    ("WorldGeneration", "tests/test_world_generation.gd"),
    ("BaselineMetrics", "tests/test_baseline_metrics.gd"),
]

total_passed = 0
total_failed = 0
completed = []
errors = []
outputs = {}
warning_count = 0


def count_tests(output):
    patterns = [
        r"PASSED:\s*(\d+)\s+FAILED:\s*(\d+)",
        r"Passed:\s*(\d+)\s*\|\s*Failed:\s*(\d+)",
        r"(\d+)\s+passed,\s*(\d+)\s+failed",
        r"PEC_WORLD_TESTS:\s*passed=(\d+)\s+failed=(\d+)",
    ]

    for pattern in patterns:
        matches = list(re.finditer(pattern, output, re.IGNORECASE))
        if matches:
            match = matches[-1]
            return int(match.group(1)), int(match.group(2))

    passed = len(re.findall(r"^PASS:", output, re.MULTILINE))
    failed = len(re.findall(r"^FAIL:", output, re.MULTILINE))
    if passed + failed:
        return passed, failed

    return None


def execute(label, command, test_suite=False):
    global total_passed, total_failed, warning_count

    try:
        result = subprocess.run(
            command,
            cwd=ROOT,
            capture_output=True,
            text=True,
            timeout=TIMEOUT_SECONDS
        )
    except subprocess.TimeoutExpired:
        errors.append(f"{label}: timeout após {TIMEOUT_SECONDS} segundos")
        return False
    except FileNotFoundError:
        errors.append(f"{label}: executável não encontrado: {command[0]}")
        return False

    output = result.stdout + "\n" + result.stderr
    outputs[label] = output

    warning_count += len(re.findall(
        r"WARNING:|SCRIPT WARNING:",
        output,
        re.IGNORECASE
    ))

    if test_suite:
        summary = count_tests(output)
        if summary is None:
            errors.append(
                f"{label}: suíte terminou sem contagem verificável."
            )
            return False

        passed, failed = summary
        total_passed += passed
        total_failed += failed

        if failed:
            errors.append(
                f"{label}: {passed} aprovados e {failed} reprovados."
            )

    if result.returncode != 0:
        errors.append(f"{label}: exit code {result.returncode}")
        relevant = [
            line for line in output.splitlines()
            if any(token in line.upper() for token in (
                "FAIL:", "ERROR:", "SCRIPT ERROR", "PARSE ERROR",
                "ASSERTION FAILED", "WARNING:"
            ))
        ]
        errors.extend(f"  {line}" for line in relevant[-30:])
        if not relevant:
            errors.append(
                "  " + "\n  ".join(output.splitlines()[-15:])
            )
        return False

    if test_suite and summary is None:
        return False

    if test_suite and summary[1] > 0:
        return False

    completed.append(label)
    return True


def persist_baseline():
    output = outputs.get("BaselineMetrics", "")
    match = re.search(
        r"^PEC_BASELINE_JSON:(\{.*\})$",
        output,
        re.MULTILINE
    )

    if not match:
        errors.append("BaselineMetrics: JSON de baseline ausente.")
        return False

    try:
        baseline = json.loads(match.group(1))

        required = [
            "schema", "seed_algorithm", "master_seed",
            "configuration", "metrics", "fingerprints",
            "generation_time_us", "repeat_generation_time_us"
        ]
        for key in required:
            if key not in baseline:
                raise ValueError(f"campo obrigatório ausente: {key}")

        if baseline["schema"] != "GENESIS_BASELINE_V1":
            raise ValueError("schema de baseline inesperado")

        fingerprints = baseline["fingerprints"]
        for key in (
            "terrain_sha256",
            "river_sha256",
            "tree_trunks_sha256",
            "tree_canopies_sha256"
        ):
            value = fingerprints.get(key, "")
            if not re.fullmatch(r"[0-9a-f]{64}", value):
                raise ValueError(f"fingerprint inválido: {key}")

        metrics = baseline["metrics"]
        report = [
            "# GENESIS — Baseline SEED_V1",
            "",
            "Registro produzido automaticamente pelo PEC.",
            "",
            f"- Seed principal: `{baseline['master_seed']}`",
            f"- Seed alternativa: `{baseline.get('alternate_seed')}`",
            f"- Algoritmo: `{baseline['seed_algorithm']}`",
            f"- Mundo: {baseline['configuration']['world_size_m']} m",
            f"- Resolução: {baseline['configuration']['resolution']} x "
            f"{baseline['configuration']['resolution']}",
            "",
            "## Métricas",
            ""
        ]

        report.extend(
            f"- {key}: `{value}`"
            for key, value in metrics.items()
        )

        report.extend(["", "## Fingerprints SHA-256", ""])
        report.extend(
            f"- {key}: `{value}`"
            for key, value in fingerprints.items()
        )

        report.extend([
            "",
            "## Tempo de geração",
            "",
            f"- Primeira geração: `{baseline['generation_time_us']} µs`",
            f"- Repetição: `{baseline['repeat_generation_time_us']} µs`",
            "",
            "Os tempos são medições locais e não representam FPS ou "
            "desempenho universal.",
            "Fingerprints são referências da configuração, seed, versão "
            "do algoritmo e ambiente registrados; não provam equivalência "
            "para todas as configurações.",
            ""
        ])

        artifacts = {
            ROOT / "tests/BASELINE_SEED_V1.json":
                json.dumps(baseline, indent=2, ensure_ascii=False) + "\n",
            ROOT / "tests/BASELINE_SEED_V1.md":
                "\n".join(report)
        }

        temporary = []
        try:
            for destination, content in artifacts.items():
                temp = destination.with_suffix(destination.suffix + ".tmp")
                temp.write_text(content)
                temporary.append((temp, destination))

            for temp, destination in temporary:
                temp.replace(destination)
        except OSError:
            for temp, _ in temporary:
                if temp.exists():
                    temp.unlink()
            raise

        return True

    except (ValueError, KeyError, TypeError, OSError) as exc:
        errors.append(f"Falha ao validar/persistir baseline: {exc}")
        return False


def main():
    print("GENESIS — PIPELINE DE EXECUÇÃO CONTÍNUA")
    print("=" * 52)

    if not (ROOT / "project/project.godot").is_file():
        errors.append("Projeto Godot não encontrado.")
    else:
        for label, script in SUITES:
            script_path = ROOT / script
            if not script_path.is_file():
                errors.append(f"Suíte ausente: {script}")
                break

            command = [
                GODOT,
                "--headless",
                "--path", str(ROOT / "project"),
                "--script", str(script_path)
            ]

            if not execute(label, command, test_suite=True):
                break

        if not errors:
            execute(
                "GodotStartup",
                [
                    GODOT,
                    "--headless",
                    "--path", str(ROOT / "project"),
                    "--quit-after", "3"
                ]
            )

        if not errors:
            persist_baseline()

    print("\n" + "=" * 52)
    print("RELATÓRIO FINAL")
    print(f"Testes aprovados: {total_passed}")
    print(f"Testes reprovados: {total_failed}")
    print(f"Avisos detectados: {warning_count}")
    print(f"Etapas concluídas: {len(completed)}")
    print(f"Etapas pendentes: {len(SUITES) + 1 - len(completed)}")

    if errors:
        print("\nFALHAS:")
        for error in errors:
            print(error)
        print("\nPIPELINE: FAILED")
        print("Baseline não deve ser considerado aprovado.")
        return 1

    print("\nETAPAS:")
    for stage in completed:
        print(f"  [OK] {stage}")

    print("  [OK] Baseline JSON e Markdown persistidos")
    print("\nPIPELINE: SUCCESS")
    print("Fase 1.4: validação automatizada aprovada.")
    print("Commit: não realizado.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
