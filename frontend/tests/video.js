export function videoOptions(testInfo) {
  return testInfo.project.use.video === 'on'
    ? { recordVideo: { dir: testInfo.outputPath('videos') } }
    : {}
}
