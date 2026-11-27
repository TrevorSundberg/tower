import brs from 'brs-node';
import bsc from 'brighterscript';

const defaultMain = 'sub Main()\nTowerRun()\nend sub\n';

export function validateBrightScript(source, main=defaultMain) {
  const program = new bsc.Program({rootDir:process.cwd(),createPackage:false,copyToStaging:false});
  try {
    program.setFile('source/program.brs', source);
    program.setFile('source/main.brs', main);
    program.validate();
    return program.getDiagnostics().map(d => ({severity:d.severity, message:d.message, line:d.range?.start.line}));
  } finally { program.dispose(); }
}

// Node simulator only. Keep both streams exactly as the simulator wrote them.
export async function runBrightScript(source, main=defaultMain) {
  const payload=await brs.createPayloadFromFileMap(new Map([
    ['source/program.brs',new Blob([source])],['source/main.brs',new Blob([main])],
    ['manifest',new Blob(['title=Tower Roku tests\nmajor_version=1\nminor_version=0\nbuild_version=0\n'])],
  ]));
  let output='', stderr='';
  const result=await brs.executeFile(payload,{stdout:{write:s=>{output+=s;}},stderr:{write:s=>{stderr+=s;}},post:false,stopOnCrash:false});
  return {output, stderr, result};
}
