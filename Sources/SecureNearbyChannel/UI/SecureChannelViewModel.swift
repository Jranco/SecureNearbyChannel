import Foundation
import Combine
import CryptoKit

@MainActor
class SecureChannelViewModel: ObservableObject {

    enum ViewState {
        case loading
        case ready(serviceID: String, characteristicID: String)
        case established
        case failed(error: Error)
    }

    @Published var viewState: ViewState = .loading

    private var peripheral: SecureChannelPeripheral?
    private let configuration: SecureChannelConfiguration
    private weak var delegate: SecureChannelClientDelegate?
    private var cancelBag: Set<AnyCancellable> = []

    init(configuration: SecureChannelConfiguration, delegate: SecureChannelClientDelegate?) {
        self.configuration = configuration
        self.delegate = delegate
    }

    func start() {
        peripheral = SecureChannelPeripheral(configuration: configuration, delegate: delegate)
        peripheral?.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                switch state {
                case .loading:
                    self?.viewState = .loading
                case .ready(let serviceID, let characteristicID):
                    self?.viewState = .ready(serviceID: serviceID, characteristicID: characteristicID)
                case .established:
                    self?.viewState = .established
                case .failed(let error):
                    self?.viewState = .failed(error: error)
                }
            }
            .store(in: &cancelBag)
    }
}
