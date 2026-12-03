# Flags plan (locations only; values live in the Lab accounts Doc)

Each scenario gets a **different flag in each half** (weeks 3–6 and 10–13), because the second Red pair watched the first half
from the Blue side. Flag format suggestion: `NS{<scenario>-<half>-<random>}`. Doc row: `Flag ATK-0x H1` / `H2`.

| Scenario | Half 1 location (describe) | Half 2 location (describe) | Placed by | Verified |
|---|---|---|---|---|
| ATK-01 | e.g. a row in the web app's database | e.g. a file only the app's admin view shows | E3 | |
| ATK-02 | e.g. `/root/` on DMZ-MC01 (proves root) | e.g. a different root-only path | E3 | |
| ATK-03 | e.g. a Jenkins credential/secret text | e.g. a job's build artefact | E3 | |
| ATK-04 | e.g. a file in the over-shared HR subfolder | e.g. a different department's folder | E2 | |
| ATK-05 | e.g. Administrator's desktop on LEGACY01 | e.g. a SYSTEM-only path | E2 | |
| ATK-06 | e.g. an attribute on a privileged object | e.g. a Domain Admins-only share | E2 | |
