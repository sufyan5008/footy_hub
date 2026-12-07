import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  // OFFICIAL GOOGLE TEST IDs
  static String get bannerAdUnitId => "ca-app-pub-3940256099942544/6300978111";
  static String get interstitialAdUnitId => "ca-app-pub-3940256099942544/1033173712";
  static String get nativeAdUnitId => "ca-app-pub-3940256099942544/2247696110";
  static String get appOpenAdUnitId => "ca-app-pub-3940256099942544/9257395921";

  

  static InterstitialAd? _interstitialAd;
  static AppOpenAd? _appOpenAd;
  static bool _isShowingAd = false;
  static bool _isInterstitialLoading = false;

  // POLICY PROTECTION: Prevent back-to-back full-screen ads
  static DateTime? _lastAdShownTime;
  static const Duration _adGap = Duration(seconds: 60); // 60s for better safety

  static bool _canShowFullScreenAd() {
    if (_isShowingAd) return false;
    if (_lastAdShownTime == null) return true;
    return DateTime.now().difference(_lastAdShownTime!) > _adGap;
  }

  // Add this method inside your AdService class
  // 5. GDPR CONSENT & INITIALIZATION
  static void handleConsentAndInitialize(VoidCallback onComplete) {
    final params = ConsentRequestParameters();

    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
          () async {
        // Check if a consent form is available and required
        if (await ConsentInformation.instance.isConsentFormAvailable()) {
          _loadAndShowConsentForm(onComplete);
        } else {
          // Not in EU/UK - continue with initialization
          _initializeAdMob(onComplete);
        }
      },
          (FormError error) {
        debugPrint("Consent update failed: ${error.message}");
        _initializeAdMob(onComplete);
      },
    );
  }

  static void _loadAndShowConsentForm(VoidCallback onComplete) {
    // Use the static method directly on ConsentForm
    ConsentForm.loadConsentForm(
          (ConsentForm consentForm) async {
        var status = await ConsentInformation.instance.getConsentStatus();
        if (status == ConsentStatus.required) {
          consentForm.show((formError) {
            if (formError != null) {
              debugPrint("Form show error: ${formError.message}");
            }
            _initializeAdMob(onComplete);
          });
        } else {
          _initializeAdMob(onComplete);
        }
      },
          (FormError formError) {
        debugPrint("Consent form load failed: ${formError.message}");
        _initializeAdMob(onComplete);
      },
    );
  }

  static void _initializeAdMob(VoidCallback onComplete) {
    MobileAds.instance.initialize().then((status) {
      debugPrint("AdMob Initialized: ${status.adapterStatuses}");
      loadAppOpenAd();
      loadInterstitial();
      onComplete(); // Tells main.dart to finish the boot process
    });
  }

  // 1. APP OPEN AD (Fixed Orientation Error)
  static void loadAppOpenAd() {
    AppOpenAd.load(
      adUnitId: appOpenAdUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) => _appOpenAd = ad,
        onAdFailedToLoad: (error) => _appOpenAd = null,
      ),
      // 'orientation' parameter removed to fix your error
    );
  }

  static void showAppOpenAd() {
    if (_appOpenAd != null && _canShowFullScreenAd()) {
      _appOpenAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdShowedFullScreenContent: (ad) {
          _isShowingAd = true;
          _lastAdShownTime = DateTime.now();
        },
        onAdDismissedFullScreenContent: (ad) {
          _isShowingAd = false;
          ad.dispose();
          _appOpenAd = null;
          loadAppOpenAd();
        },
      );
      _appOpenAd!.show();
    }
  }

  // --- 2. INTERSTITIAL AD (Policy Compliant) ---
  static void loadInterstitial() {
    if (_isInterstitialLoading || _interstitialAd != null) return;

    _isInterstitialLoading = true;
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialLoading = false;
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isInterstitialLoading = false;
          debugPrint('Interstitial failed to load: $error');
        },
      ),
    );
  }

  /// Shows the Interstitial ad with a callback to continue app flow
  static void showInterstitial({required VoidCallback onNext}) {
    // 1. If ad isn't ready or cooldown is active, just skip to the next screen
    // Change this inside showInterstitial:
    if (_interstitialAd == null || !_canShowFullScreenAd()) {
      onNext();
      // Only load if we don't have one and aren't already trying to get one
      if (_interstitialAd == null && !_isInterstitialLoading) {
        loadInterstitial();
      }
      return;
    }
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        _isShowingAd = true;
        _lastAdShownTime = DateTime.now();
      },
      onAdDismissedFullScreenContent: (ad) {
        _isShowingAd = false;
        ad.dispose();
        _interstitialAd = null;
        loadInterstitial(); // Pre-load the next one immediately
        onNext(); // Continue to the match details
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _isShowingAd = false;
        ad.dispose();
        _interstitialAd = null;
        loadInterstitial();
        onNext();
      },
    );

    _interstitialAd!.show();
  }

  // 3. NATIVE & BANNER (Safe to show simultaneously with others)
  static NativeAd loadNativeAd({required bool isDarkMode, required Function(Ad) onAdLoaded,Function(Ad, LoadAdError)? onAdFailedToLoad,}) {
    return NativeAd(
      adUnitId: nativeAdUnitId,
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        cornerRadius: 12.0,

        primaryTextStyle: NativeTemplateTextStyle(
          textColor: isDarkMode ? Colors.white : Colors.black,
          backgroundColor: Colors.transparent,
          size: 14, // Explicit size helps the validator
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: isDarkMode ? Colors.white70 : Colors.black87,
          backgroundColor: Colors.transparent,
          size: 12,
        ),
        tertiaryTextStyle: NativeTemplateTextStyle(
          textColor: isDarkMode ? Colors.white54 : Colors.black54,
          backgroundColor: Colors.transparent,
          size: 12,
        ),
        // CRITICAL: Ensure the button text fits so it doesn't overflow
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: Colors.white,
          backgroundColor: const Color(0xFFD32F2F), // Your secondaryRed
          size: 14,
        ),
      ),
      listener: NativeAdListener(
        onAdLoaded: onAdLoaded,
        onAdFailedToLoad: (ad, error) {
          if (onAdFailedToLoad != null) {
            onAdFailedToLoad(ad, error);
          } else {
            ad.dispose(); // Default behavior
          }
        },
      ),
    )..load();
  }

  // --- 4. BANNER AD (Policy Compliant) ---
  static BannerAd loadBannerAd({required Function(Ad) onAdLoaded}) {
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner, // Standard 320x50 banner
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: onAdLoaded,
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner Ad failed to load: $error');
          ad.dispose();
        },
      ),
    )..load();
  }
}