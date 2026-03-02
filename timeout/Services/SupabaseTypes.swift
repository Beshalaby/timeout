import Foundation

struct TransferParams: Encodable, Sendable {
    let sender_id: UUID
    let receiver_id: UUID
    let amount: Int
    let proposal_id: UUID
}

struct MessageInsert: Encodable, Sendable {
    let circle_id: UUID
    let user_id: UUID
    let content: String
}
