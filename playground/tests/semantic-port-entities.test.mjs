import {testMatrixSubject} from './semantic_port_fixture.mjs';

for (const name of ['entity_pages', 'entity_tables', 'entity_stage_ownership']) testMatrixSubject(name);
