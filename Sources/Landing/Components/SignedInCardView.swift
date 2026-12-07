import SwiftUI

/// The dark-navy signed-in identity card: avatar circle (initials derived
/// from the model, never hard-coded — story AC 8), full name + phone, and
/// an inner pill reading "Authenticated via Okta · Customer <id>" whose
/// tick is the ONE non-palette colour in this slice.
struct SignedInCardView: View {
    let customer: LandingCustomer

    /// The card's three derived strings. Non-private so tests can assert
    /// on what the card DISPLAYS (initials, name, pill copy) rather than
    /// reading back the `customer` they just passed in.
    var initials: String {
        InitialsFormatting.initials(firstName: customer.firstName, lastName: customer.lastName)
    }

    var fullName: String {
        "\(customer.firstName) \(customer.lastName)"
    }

    var authenticationPillText: String {
        "Authenticated via Okta \u{00B7} Customer \(customer.customerId)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Palette.surface.opacity(0.16))
                    Text(initials)
                        .font(.title3.bold())
                        .foregroundColor(Palette.surface)
                }
                .frame(width: 56, height: 56)

                VStack(alignment: .leading, spacing: 4) {
                    Text(fullName)
                        .font(.headline)
                        .foregroundColor(Palette.surface)
                    Text(customer.phone)
                        .font(.subheadline)
                        .foregroundColor(Palette.surface.opacity(0.8))
                }

                Spacer()
            }

            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(Palette.tickGreen)
                Text(authenticationPillText)
                    .font(.footnote)
                    .foregroundColor(Palette.surface)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Palette.surface.opacity(0.12))
            .clipShape(Capsule())
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.signedInCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 20)
    }
}

#Preview {
    SignedInCardView(customer: LandingSampleData.sample.customer)
        .padding(.vertical, 24)
        .background(Palette.background)
}
