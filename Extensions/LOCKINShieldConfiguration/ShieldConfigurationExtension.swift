import ManagedSettings
import ManagedSettingsUI
import UIKit

final class LockinShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        let name = application.localizedDisplayName ?? "this app"
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: UIColor.black,
            icon: UIImage(systemName: "lock.shield.fill"),
            title: ShieldConfiguration.Label(text: "Earn your screen time.", color: .white),
            subtitle: ShieldConfiguration.Label(
                text: "Open LOCKIN to complete your Exercise-to-Unlock challenge or finish your active focus block before opening \(name).",
                color: .lightGray
            ),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Return to Focus", color: .white),
            primaryButtonBackgroundColor: UIColor(red: 10/255, green: 132/255, blue: 255/255, alpha: 1),
            secondaryButtonLabel: ShieldConfiguration.Label(text: "Open LOCKIN to Unlock", color: .systemGray)
        )
    }
}
