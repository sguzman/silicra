# Engineering and publication policy

## Artifact hierarchy
components -> boards -> devices -> racks -> facilities. Give each asset a stable ID, revision, dependencies, interface assumptions (electrical, mechanical, data, power, thermal), provenance and evidence links. An assembly references component revisions rather than duplicating them.

## Evidence labels
- Proposed: scoped idea only.
- Conceptual: original diagram or analytical model, not electrically validated.
- Simulated: identified test conditions, simulator version and reproducible results.
- Design-checked: recorded electrical/design-rule checks; not a guarantee of function.
- Physically tested: measured results with test setup and limits.

These are evidence labels, not blanket safety or manufacturing approvals. An assembly does not inherit proof of system behavior from its parts.

## Design records
Each project directory should contain requirements, source ledger, interface manifest, schematic/PCB or RTL source as appropriate, simulations, checks, generated assets, limitations and changelog. Use SI units and specify assumptions and uncertainty. Do not publish unreproduced performance claims.

## Third-party studies
Keep reference studies separate from original designs. Use public specifications, independent diagrams and lawfully obtained observations. Record citations, unknowns and scope; do not redistribute confidential or leaked files, proprietary firmware, exact manufacturer artwork or unlicensed CAD. Do not imply affiliation. Any exact replica, commercial fabrication or questionable publication needs separate IP review. Mexican industrial-property law Article 164 addresses lawful observation/study/disassembly/testing in the absence of confidentiality obligations, not blanket permission to copy or manufacture. This is a project policy, not legal advice.

Sources:
- https://mexico.justia.com/federales/leyes/ley-federal-de-proteccion-a-la-propiedad-industrial/ (Art. 164, 57)
- https://www.asus.com/motherboards-components/motherboards/prime/prime-b650-plus/techspec/

## Safety
Begin with low-voltage projects and simulation. No connection to live equipment, mains or high-current prototype without a separately reviewed test plan. Design checks and simulations do not establish hardware safety.
