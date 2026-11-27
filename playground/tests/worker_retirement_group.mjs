// Install the owner-port listener before the boundary wrapper yields to its dynamic import.
import '../src/compiler-worker-group.mjs';
import './worker_retirement_boundary.mjs?mode=tower';
