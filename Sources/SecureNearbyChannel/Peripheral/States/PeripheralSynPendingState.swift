import Foundation
import CoreBluetooth

/// Waiting for the central to send a SYN. No-op until a write arrives.
class PeripheralSynPendingState: PeripheralBaseState {}
