# Lähiapteekki iPhone-simulaattorissa

Tarvitset Macin, Xcoden ja asennetun iOS 17:n tai uudemman simulaattorin. Xcodessa simulaattorit löytyvät kohdasta Settings → Components tai Platforms.

1. Lataa [Lahella-Simulator.zip](https://github.com/jehkis/nearest-pharmacy-ios/releases/latest/download/Lahella-Simulator.zip) ja pura se Finderissa.
2. Avaa Xcode → Open Developer Tool → Simulator. Valitse File → Open Simulator ja käynnistä iPhone.
3. Vedä purettu Lahella.app simulaattorin näytölle ja avaa Lähiapteekki.
4. Kokeile hakua kirjoittamalla Oulu. Voit myös valita Simulator → Features → Location → Custom Location ja asettaa Tampereen koordinaatit 61.49911, 23.78712. Paina sovelluksessa Käytä sijaintiani ja salli paikannus.

Paketti on tarkoitettu vain Applen iOS-simulaattorille. Oikealla iPhonella voit kokeilla [web-versiota Safarissa](https://jehkis.github.io/nearest-pharmacy-web/) tai kääntää SwiftUI-projektin omalla allekirjoituksella Xcodessa.
