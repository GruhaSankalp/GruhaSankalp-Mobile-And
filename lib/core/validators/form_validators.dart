/// Client-side form validators mirroring GruhaSankalp-Backend `Validators.cs`
/// and GruhaSankalp web frontend forms 1:1.
abstract class FormValidators {
  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _indianMobileStart = RegExp(r'^[6-9]');
  static final RegExp _phoneCharsOnly = RegExp(r'^[\d+\s-]+$');
  static final RegExp _isoDateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Extracts local 10 digits if the user entered `+91...` or `91...`.
  static String extractIndianLocalDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('91') && digits.length == 12) {
      return digits.substring(2);
    }
    return digits;
  }

  /// Mirrors web `LoginForm.tsx` `validateEmailOrPhone`.
  static String? validateEmailOrPhone(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Email address or mobile number is required.';
    }
    final phoneDigits = trimmed.replaceAll(RegExp(r'\D'), '');
    final looksLikePhone = _phoneCharsOnly.hasMatch(trimmed) ||
        (phoneDigits.length >= 7 && !trimmed.contains('@'));

    if (looksLikePhone) {
      final local = extractIndianLocalDigits(trimmed);
      if (local.length != 10) {
        return 'Please enter a valid 10-digit mobile number.';
      }
      if (!_indianMobileStart.hasMatch(local)) {
        return 'Mobile number must start with 6, 7, 8, or 9.';
      }
      return null;
    }

    if (trimmed.length > 255) {
      return 'Email address must be at most 255 characters.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address (e.g. name@example.com).';
    }
    return null;
  }

  /// Strict 10-digit Indian mobile validation (accepts optional `+91` / `91`).
  static String? validatePhone(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Mobile number is required.';
    }
    final local = extractIndianLocalDigits(trimmed);
    if (local.length != 10) {
      return 'Please enter a valid 10-digit mobile number.';
    }
    if (!_indianMobileStart.hasMatch(local)) {
      return 'Mobile number must start with 6, 7, 8, or 9.';
    }
    return null;
  }

  /// Relaxed backend check for Visit / Enquiry modals (`MinimumLength(10)` digits).
  static String? validateContactPhone(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Phone number is required.';
    }
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 20) {
      return 'Please enter a valid 10-digit mobile number.';
    }
    return null;
  }

  static String? validateOtp(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return 'Verification code is required.';
    }
    if (digits.length != 6) {
      return 'Please enter the 6-digit OTP.';
    }
    return null;
  }

  /// Matches `SignupValidator` / `VisitValidator` email rules.
  static String? validateEmail(String? value, {bool required = false}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return required ? 'Email address is required.' : null;
    }
    if (trimmed.length > 255) {
      return 'Email address must be at most 255 characters.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  /// Matches `AuthService.UpdateMeAsync` (3..120) & `SignupValidator` (NotEmpty, <=120).
  static String? validateFullName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Full name is required.';
    }
    if (trimmed.length < 3) {
      return 'Name must be at least 3 characters.';
    }
    if (trimmed.length > 120) {
      return 'Name must be at most 120 characters.';
    }
    return null;
  }

  /// Matches backend `LoginValidator`: NotEmpty, MinimumLength(6).
  static String? validateLoginPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) {
      return 'Password is required.';
    }
    if (v.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  /// Matches backend `SignupValidator`: NotEmpty, MinimumLength(8).
  static String? validateSignupPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) {
      return 'Password is required.';
    }
    if (v.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    return null;
  }

  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }

  // ── CreatePropertyValidator parity ──────────────────────────────────────

  static String? validatePropertyTitle(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) return 'Listing title is required.';
    if (t.length < 4) return 'Title must be at least 4 characters.';
    if (t.length > 100) return 'Title must be at most 100 characters.';
    return null;
  }

  static String? validateCity(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) return 'City is required.';
    if (t.length < 2) return 'City must be at least 2 characters.';
    return null;
  }

  static String? validateLocality(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Locality is required.';
    return null;
  }

  static String? validatePrice(String? value) {
    final cleaned = (value ?? '').replaceAll(RegExp(r'[,₹\s]'), '');
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid price greater than 0.';
    }
    return null;
  }

  static String? validateArea(String? value) {
    final cleaned = (value ?? '').replaceAll(RegExp(r'[,\s]'), '');
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed < 50) {
      return 'Area must be at least 50 sq ft.';
    }
    return null;
  }

  static String? validateDescription(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) return 'Description is required.';
    if (t.length > 2000) {
      return 'Description must be at most 2000 characters.';
    }
    return null;
  }

  // ── VisitValidator & EnquiryValidator parity ────────────────────────────

  static String? validateVisitDate(String? value, {DateTime? nowUtc}) {
    final d = (value ?? '').trim();
    if (!_isoDateRegex.hasMatch(d)) {
      return 'Pick a valid visit date (YYYY-MM-DD).';
    }
    final now = (nowUtc ?? DateTime.now().toUtc());
    final todayStr =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if (d.compareTo(todayStr) < 0) {
      return 'Visit date must be today or in the future.';
    }
    return null;
  }

  static String? validateEnquiryMessage(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) return 'Please enter a message for the owner.';
    if (t.length > 2000) return 'Message must be at most 2000 characters.';
    return null;
  }
}
