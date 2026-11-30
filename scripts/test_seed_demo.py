import json
from datetime import date, datetime
from pathlib import Path
from typing import Any

import pytest
import seed_demo

REF = date(2026, 10, 16)  # un vendredi


def _data(seed: int = 42) -> dict[str, Any]:
    return seed_demo.generate_demo_data(seed, family_count=30, weeks=8, reference_date=REF)


def test_deterministe() -> None:
    assert _data(1) == _data(1)
    assert _data(1) != _data(2)


def test_integrite_referentielle() -> None:
    data = _data()
    family_ids = {family["id"] for family in data["families"]}
    member_ids = {member["id"] for member in data["members"]}
    assert all(member["family_id"] in family_ids for member in data["members"])
    assert all(family["head_member_id"] in member_ids for family in data["families"])
    assert all(group["leader_id"] in member_ids for group in data["groups"])
    all_ids = [
        item["id"] for key in ("families", "members", "groups", "services") for item in data[key]
    ]
    assert len(all_ids) == len(set(all_ids))
    assert len(data["groups"]) == 5
    assert len({group["leader_id"] for group in data["groups"]}) == 5


def test_telephones_fictifs_et_uniques() -> None:
    phones = [m["phone_number"] for m in _data()["members"] if m["phone_number"] is not None]
    assert phones
    assert all(phone.startswith("+2430") for phone in phones)
    assert len(phones) == len(set(phones))


def test_aucun_nom_reel_du_projet() -> None:
    dump = json.dumps(_data(), ensure_ascii=False)
    assert "Kayembe" not in dump
    assert "Israël" not in dump


def test_cultes() -> None:
    services = _data()["services"]
    dominicaux = [s for s in services if s["type"] == "dominical"]
    devotions = [s for s in services if s["type"] == "devotion_aube"]
    assert {s["type"] for s in services} == {"dominical", "devotion_aube"}
    assert [s["series_number"] for s in dominicaux] == list(range(1, 9))
    assert all(s["series_name"] == "LUMIÈRE" for s in dominicaux)
    assert all(datetime.fromisoformat(s["starts_at"]).weekday() == 6 for s in dominicaux)
    for service in devotions:
        start = datetime.fromisoformat(service["starts_at"])
        assert start.weekday() in (1, 2, 3, 4)
        assert start.hour == 6
    assert all(datetime.fromisoformat(s["starts_at"]).date() <= REF for s in services)


def test_ecriture_du_fichier(tmp_path: Path) -> None:
    out = tmp_path / "demo.json"
    code = seed_demo.main(["--sortie", str(out), "--date", "2026-10-16"])
    assert code == 0
    written = json.loads(out.read_text(encoding="utf-8"))
    assert written["meta"]["fictif"] is True
    assert len(written["members"]) > 0


def test_parametres_invalides(tmp_path: Path) -> None:
    with pytest.raises(SystemExit):
        seed_demo.main(["--familles", "3", "--sortie", str(tmp_path / "x.json")])
    with pytest.raises(SystemExit):
        seed_demo.main(["--semaines", "0", "--sortie", str(tmp_path / "x.json")])
