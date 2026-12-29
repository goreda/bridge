// CoreML: the model-loading and tensor surface Depth.swift drives (depth kits, the NUNIF CoreML runner,
// the compute-plan self test).
//
// SOURCE OF EVERY SIGNATURE. Each declaration is Core ML's documented Swift API. The tree's call sites
// are the check. Bodies are empty: nothing is loaded or evaluated here.
//
// This proves signatures and types, not Core ML's inference.

@_exported import Foundation

// MARK: - Configuration
// Established by: MLModelConfiguration - computeUnits: MLComputeUnits, functionName: String?,
// preferredMetalDevice: MTLDevice?. The tree sets computeUnits only.
public enum MLComputeUnits: Int {
    case cpuOnly = 0
    case cpuAndGPU = 1
    case all = 2
    case cpuAndNeuralEngine = 3
}

open class MLModelConfiguration: NSObject {
    public override init() { super.init() }
    open var computeUnits: MLComputeUnits = .all
    open var functionName: String?
    open var preferredMetalDevice: AnyObject?
}

// MARK: - Model
// Established by: MLModel -
//   init(contentsOf url: URL, configuration: MLModelConfiguration) throws
//   class func compileModel(at url: URL) throws -> URL
//   var modelDescription: MLModelDescription { get }
//   func prediction(from input: MLFeatureProvider) throws -> MLFeatureProvider
//   func prediction(from input: MLFeatureProvider, options: MLPredictionOptions) throws -> MLFeatureProvider
open class MLModel: NSObject {
    public init(contentsOf url: URL, configuration: MLModelConfiguration) throws { super.init() }
    public init(contentsOf url: URL) throws { super.init() }
    open class func compileModel(at url: URL) throws -> URL { url }
    open var modelDescription: MLModelDescription { MLModelDescription() }
    open func prediction(from input: MLFeatureProvider) throws -> MLFeatureProvider { MLDictionaryFeatureProvider() }
    open func prediction(from input: MLFeatureProvider,
                         options: MLPredictionOptions) throws -> MLFeatureProvider { MLDictionaryFeatureProvider() }
}

open class MLPredictionOptions: NSObject {
    public override init() { super.init() }
    open var usesCPUOnly: Bool = false
}

// MARK: - Feature values
// Established by: MLFeatureValue - init(multiArray:), init(double:), init(int64:), init(string:),
// multiArrayValue: MLMultiArray?, doubleValue: Double, int64Value: Int64.
open class MLFeatureValue: NSObject {
    public init(multiArray value: MLMultiArray) { super.init() }
    public init(double value: Double) { super.init() }
    public init(int64 value: Int64) { super.init() }
    public init(string value: String) { super.init() }
    open var multiArrayValue: MLMultiArray? { nil }
    open var doubleValue: Double { 0 }
    open var int64Value: Int64 { 0 }
    open var stringValue: String { "" }
    open var type: MLFeatureType { .invalid }
}

// Established by: MLFeatureType - the cases MLFeatureValue.type reports.
public enum MLFeatureType: Int {
    case invalid = 0
    case int64 = 1
    case double = 2
    case string = 3
    case image = 4
    case multiArray = 5
    case dictionary = 6
    case sequence = 7
}

// MARK: - Feature providers
// Established by: MLFeatureProvider - var featureNames: Set<String> { get },
// func featureValue(for featureName: String) -> MLFeatureValue?
public protocol MLFeatureProvider {
    var featureNames: Set<String> { get }
    func featureValue(for featureName: String) -> MLFeatureValue?
}

// Established by: MLDictionaryFeatureProvider - init(dictionary: [String : Any]) throws,
// subscript(key: String) -> MLFeatureValue? { get }.
open class MLDictionaryFeatureProvider: NSObject, MLFeatureProvider {
    public init(dictionary: [String: Any]) throws { super.init() }
    public override init() { super.init() }
    open var featureNames: Set<String> { [] }
    open func featureValue(for featureName: String) -> MLFeatureValue? { nil }
    open subscript(key: String) -> MLFeatureValue? { nil }
}

// MARK: - Multi arrays
// Established by: MLMultiArray -
//   init(shape: [NSNumber], dataType: MLMultiArrayDataType) throws
//   init(pixelBuffer: CVPixelBuffer, shape: [NSNumber]) throws
//   var shape: [NSNumber] { get }, var strides: [NSNumber] { get }, var count: Int { get },
//   var dataType: MLMultiArrayDataType { get }, var pixelBuffer: CVPixelBuffer? { get },
//   subscript(idx: Int) -> NSNumber { get set }
public enum MLMultiArrayDataType: Int {
    case double = 0x10000
    case float32 = 0x10001
    case int32 = 0x20000
    case float16 = 0x10010
}

open class MLMultiArray: NSObject {
    public init(shape: [NSNumber], dataType: MLMultiArrayDataType) throws { super.init() }
    public override init() { super.init() }
    open var shape: [NSNumber] { [] }
    open var strides: [NSNumber] { [] }
    open var count: Int { 0 }
    open var dataType: MLMultiArrayDataType { .float32 }
    open var pixelBuffer: AnyObject? { nil }
    /// Established by: MLMultiArray.dataPointer - Core ML documents
    /// `var dataPointer: UnsafeMutableRawPointer { get }`. The type has to be the pointer type: an
    /// `AnyObject` here would accept `.bindMemory` and prove nothing.
    open var dataPointer: UnsafeMutableRawPointer { UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1) }
    open subscript(idx: Int) -> NSNumber {
        get { 0 }
        set {}
    }
}

// MARK: - Model description
// Established by: MLModelDescription - var inputDescriptionsByName: [String : MLFeatureDescription] { get },
// var outputDescriptionsByName: [String : MLFeatureDescription] { get }.
open class MLModelDescription: NSObject {
    open var inputDescriptionsByName: [String: MLFeatureDescription] { [:] }
    open var outputDescriptionsByName: [String: MLFeatureDescription] { [:] }
}

// Established by: MLFeatureDescription - var name: String { get }, var type: MLFeatureType { get },
// var multiArrayConstraint: MLMultiArrayConstraint? { get }.
open class MLFeatureDescription: NSObject {
    open var name: String { "" }
    open var type: MLFeatureType { .invalid }
    open var multiArrayConstraint: MLMultiArrayConstraint? { nil }
}

// Established by: MLMultiArrayConstraint - var shape: [NSNumber] { get }, var dataType: MLMultiArrayDataType { get }.
open class MLMultiArrayConstraint: NSObject {
    open var shape: [NSNumber] { [] }
    open var dataType: MLMultiArrayDataType { .float32 }
}

// MARK: - Compute plan
// Established by: MLComputePlan (macOS 14.4+) - class func load(contentsOf: URL, configuration: MLModelConfiguration)
// async throws -> MLComputePlan, func computeDeviceUsage(forOperation: MLComputePlan.Operation) -> MLComputeDevice?
// (the tree reads per-operation device usage and buckets the ops by device name).
open class MLComputePlan: NSObject {
    public class func load(contentsOf url: URL, configuration: MLModelConfiguration) async throws -> MLComputePlan { MLComputePlan() }
    open var modelStructure: MLModelStructure { .pipeline(.init()) }
    open func computeDeviceUsage(forOperation operation: MLModelStructure.Program.Operation) -> MLComputeDevice? { nil }
}

// Established by: MLModelStructure - Core ML documents it as an ENUM whose cases carry the structure:
// `.program(MLModelStructure.Program)`, `.neuralNetwork(MLModelStructure.NeuralNetwork)`,
// `.pipeline(MLModelStructure.Pipeline)`. A class with a `program` property is the wrong shape: it makes a
// correct `case .program(let ...)` match fail. Same class of stub bug as AVAssetSegmentType.separableSegment.
public enum MLModelStructure {
    case program(Program)
    case neuralNetwork(NeuralNetwork)
    case pipeline(Pipeline)

    open class Program: NSObject {
        open var functions: [String: Program.Function] { [:] }
    }
    open class NeuralNetwork: NSObject {}
    open class Pipeline: NSObject {
        open var submodels: [MLModelStructure] { [] }
    }
}

extension MLModelStructure.Program {
    open class Function: NSObject {
        // Core ML documents `var block: MLModelStructure.Program.Block` (non-optional); an optional here is a
        // stub shape error, because a correct `.operations` read off it would not compile.
        open var block: MLModelStructure.Program.Block { .init() }
    }
    open class Block: NSObject {
        open var operations: [MLModelStructure.Program.Operation] { [] }
    }
    open class Operation: NSObject {
        open var name: String { "" }
    }
}

// Established by: MLComputeDevice - an enum with .cpu, .gpu, .neuralEngine cases.
public enum MLComputeDevice {
    case cpu(MLCPUComputeDevice)
    case gpu(MLGPUComputeDevice)
    case neuralEngine(MLNeuralEngineComputeDevice)
}

open class MLCPUComputeDevice: NSObject {}
open class MLGPUComputeDevice: NSObject {}
open class MLNeuralEngineComputeDevice: NSObject {}
