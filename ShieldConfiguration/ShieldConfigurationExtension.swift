import ManagedSettings
import ManagedSettingsUI
import UIKit

class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    
    // Premium purple/violet theme color matching the app
    private let themeColor = UIColor(red: 0.35, green: 0.20, blue: 0.55, alpha: 1.0)
    
    // 100 motivational/humorous phrases
    private let phrases = [
        "You have better things to do, buddy.",
        "Lock in, bro!",
        "What are you doing with your life?",
        "Touch grass instead.",
        "Your future self will thank you.",
        "Is this really worth your time?",
        "Go drink some water.",
        "The grind never stops... but scrolling should.",
        "Your goals aren't gonna achieve themselves.",
        "Remember why you started.",
        "This app isn't paying your bills.",
        "Put the phone down. Slowly.",
        "Your potential is being wasted here.",
        "Time is money, and you're broke.",
        "The algorithm can wait.",
        "Be the main character of your life.",
        "Discipline > motivation.",
        "Winners don't doom scroll.",
        "You're better than this.",
        "Go call your mom instead.",
        "Read a book or something.",
        "Fresh air exists, you know.",
        "Your screen time stats are crying.",
        "This is a sign to focus.",
        "The real world misses you.",
        "You didn't wake up for this.",
        "Chase dreams, not likes.",
        "Your brain needs a break.",
        "Step away from the device.",
        "Be present in the moment.",
        "Your attention is valuable.",
        "Don't let the app win.",
        "You're capable of more.",
        "Take a walk instead.",
        "Productivity awaits!",
        "The gym is calling.",
        "Invest in yourself.",
        "Your time is precious.",
        "Break the cycle today.",
        "Be intentional with your time.",
        "Less scrolling, more living.",
        "You've got places to be.",
        "Start that project you've been avoiding.",
        "Your dreams require action.",
        "Level up in real life.",
        "The best version of you is waiting.",
        "Make your ancestors proud.",
        "You're wasting your prime years.",
        "Go be legendary.",
        "Champions take breaks from their phones.",
        "Your brain cells are begging you.",
        "Do something you'll be proud of.",
        "The world needs what you've got.",
        "Stop procrastinating!",
        "You're meant for greatness.",
        "This isn't serving you.",
        "Reclaim your focus.",
        "Your attention span thanks you.",
        "Go create something.",
        "The real prize is outside this app.",
        "You've got emails to ignore productively.",
        "Channel this energy elsewhere.",
        "Be the person your dog thinks you are.",
        "Your future empire won't build itself.",
        "Log off and lock in.",
        "You're stronger than the algorithm.",
        "Make today count.",
        "Your phone addiction is showing.",
        "Time for something meaningful.",
        "Be present. Be powerful.",
        "The grindset has spoken.",
        "You've got better moves to make.",
        "Opportunity cost is real.",
        "Your comfort zone is overrated.",
        "Go meditate or something.",
        "Success requires sacrifice.",
        "The hustle doesn't scroll.",
        "Your potential is unlimited.",
        "Make moves, not memes.",
        "Be a doer, not a scroller.",
        "Your life is happening NOW.",
        "Get after it!",
        "No more excuses.",
        "Rise and grind (for real this time).",
        "Your competition is working.",
        "Stay hungry, stay focused.",
        "The clock is ticking.",
        "Make it happen.",
        "You're in your flop era right now.",
        "This isn't the flex you think it is.",
        "Plot twist: go be productive.",
        "Main characters don't doom scroll.",
        "Your Roman Empire should be success.",
        "Give your brain a treat (not this app).",
        "You literally have things to do.",
        "The vibes are off in this app.",
        "Time to enter your productive era.",
        "You're giving... phone addiction.",
        "Slay elsewhere, bestie.",
        "This is not it, chief."
    ]
    
    private func randomPhrase() -> String {
        return phrases.randomElement() ?? "Time for a break!"
    }
    
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterialDark,
            backgroundColor: themeColor,
            title: ShieldConfiguration.Label(
                text: "TIMEOUT!",
                color: .white
            ),
            subtitle: ShieldConfiguration.Label(
                text: randomPhrase(),
                color: UIColor(white: 1.0, alpha: 0.85)
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "Got It",
                color: themeColor
            ),
            primaryButtonBackgroundColor: .white,
            secondaryButtonLabel: ShieldConfiguration.Label(
                text: "Need More Time",
                color: UIColor(white: 1.0, alpha: 0.5)
            )
        )
    }
    
    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterialDark,
            backgroundColor: themeColor,
            title: ShieldConfiguration.Label(
                text: "TIMEOUT!",
                color: .white
            ),
            subtitle: ShieldConfiguration.Label(
                text: randomPhrase(),
                color: UIColor(white: 1.0, alpha: 0.85)
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "Got It",
                color: themeColor
            ),
            primaryButtonBackgroundColor: .white
        )
    }
    
    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterialDark,
            backgroundColor: themeColor,
            title: ShieldConfiguration.Label(
                text: "TIMEOUT!",
                color: .white
            ),
            subtitle: ShieldConfiguration.Label(
                text: randomPhrase(),
                color: UIColor(white: 1.0, alpha: 0.85)
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "Close Tab",
                color: themeColor
            ),
            primaryButtonBackgroundColor: .white
        )
    }
    
    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterialDark,
            backgroundColor: themeColor,
            title: ShieldConfiguration.Label(
                text: "TIMEOUT!",
                color: .white
            ),
            subtitle: ShieldConfiguration.Label(
                text: randomPhrase(),
                color: UIColor(white: 1.0, alpha: 0.85)
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "Go Back",
                color: themeColor
            ),
            primaryButtonBackgroundColor: .white
        )
    }
}
