
let mainFixture = fixture("photon-sharp.glsl")
let temporalFixture = fixture("photon-sharp-temporal.glsl")

let mainEmitted = PhotonSharpShaderGenerator.emitGLSL(route: .main)
let temporalEmitted = PhotonSharpShaderGenerator.emitGLSL(route: .temporal)

check("main.byteEqual", mainEmitted == mainFixture)
check("temporal.byteEqual", temporalEmitted == temporalFixture)
check("main.length", mainEmitted.utf8.count == 19638)
check("temporal.length", temporalEmitted.utf8.count == 21755)
