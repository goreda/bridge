// portable/main.swift
// VRProjectionProbeParse portable check: ffprobe side-data parsing contract (projection/stereo mapping, tb merge, sv3d bounds) of VRProjectionProbe Result/coversHalfSphere/parse, extracted verbatim from the real Stereo/StereoDetection.swift by run.sh. Linux headless; not native, no product code.
// Uses: Foundation
// Engine: none
import Foundation

var bad = 0, n = 0
func check(_ ok: Bool, _ what: String) { n += 1; if !ok { bad += 1; print("MISMATCH", what) } }
func probe(_ json: String) -> VRProjectionProbe.Result { VRProjectionProbe.parse(Data(json.utf8)) }

// Invalid or stream-less JSON never invents evidence.
var r = probe("not json")
check(r.projection == nil && !r.stereoSBS && !r.stereoTopBottom && r.status == "invalidProbeJSON", "invalid JSON refused")
r = probe("{}")
check(r.status == "invalidProbeJSON", "missing streams refused")
r = probe("{\"streams\":[{}]}")
check(r.status == "metadataAbsent" && r.projection == nil, "stream without side data keeps metadataAbsent")

// Stereo 3D side data sets the stereo flags, nothing more.
r = probe("{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Stereo 3D\",\"type\":\"side by side\"}]}]}")
check(r.stereoSBS && !r.stereoTopBottom && r.projection == nil, "sbs side data")
r = probe("{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Stereo 3D\",\"type\":\"top and bottom\"}]}]}")
check(r.stereoTopBottom && !r.stereoSBS && r.projection == nil, "tb side data")

// Spherical mapping: only half-equirect or tiled-equirect covering a half sphere counts as vr180.
r = probe("{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Spherical Mapping\",\"projection\":\"half equirectangular\"}]}]}")
check(r.projection == "vr180" && r.status == "projectionMetadata", "half equirect -> vr180")
r = probe("{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Spherical Mapping\",\"projection\":\"equirectangular\"}]}]}")
check(r.projection == "vr360-mono", "equirect -> vr360-mono")
r = probe("{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Spherical Mapping\",\"projection\":\"rectilinear\"}]}]}")
check(r.projection == nil && r.status == "projectionMetadata", "rectilinear is no VR evidence")
r = probe("{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Spherical Mapping\",\"projection\":\"cubemap\"}]}]}")
check(r.projection == "unsupported", "unknown projection -> unsupported")

// sv3d tiled equi: 0.32 fixed bounds must cover 180 wide, nothing cropped vertically.
let half = 1073741824.0 // 2^30; left+right must total half the 2^32 turn for 180 wide
func tiled(_ l: Double, _ rr: Double, _ t: Double, _ b: Double) -> String {
    "{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Spherical Mapping\",\"projection\":\"tiled equirectangular\",\"bound_left\":\(l),\"bound_right\":\(rr),\"bound_top\":\(t),\"bound_bottom\":\(b)}]}]}" }
r = probe(tiled(half, half, 0, 0))
check(r.projection == "vr180", "tiled equi covering 180x180 -> vr180")
r = probe(tiled(half, half + half, 0, 0))
check(r.projection == "unsupported", "tiled equi wider than half sphere is not vr180")
r = probe(tiled(half, half, half, 0))
check(r.projection == "unsupported", "vertically cropped tiled equi is not vr180")
check(VRProjectionProbe.coversHalfSphere(["bound_left": "1073741824", "bound_right": "1073741824"]), "string bounds parse")
check(!VRProjectionProbe.coversHalfSphere(["bound_left": 1073741824.0]), "missing bound_right refused")

// Container tags set stereo flags; tb merges into the projection name.
r = probe("{\"streams\":[{\"tags\":{\"stereo_mode\":\"left_right\"}}]}")
check(r.stereoSBS && !r.stereoTopBottom, "stereo_mode tag sbs")
r = probe("{\"streams\":[{\"tags\":{\"stereo_mode\":\"top_bottom\"}}]}")
check(r.stereoTopBottom && !r.stereoSBS, "stereo_mode tag tb")
r = probe("{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Spherical Mapping\",\"projection\":\"half equirectangular\"},{\"side_data_type\":\"Stereo 3D\",\"type\":\"top and bottom\"}]}]}")
check(r.projection == "vr180-tb" && r.stereoTopBottom, "tb merges into vr180-tb")
r = probe("{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Spherical Mapping\",\"projection\":\"equirectangular\"},{\"side_data_type\":\"Stereo 3D\",\"type\":\"top and bottom\"}]}]}")
check(r.projection == "vr360-tb", "tb merges into vr360-tb")
r = probe("{\"streams\":[{\"side_data_list\":[{\"side_data_type\":\"Spherical Mapping\",\"projection\":\"cubemap\"},{\"side_data_type\":\"Stereo 3D\",\"type\":\"top and bottom\"}]}]}")
check(r.projection == "unsupported", "tb does not touch unsupported")

print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
