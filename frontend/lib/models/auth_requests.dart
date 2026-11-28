/// Body of `POST /auth/login`.
class SignInRequest {
  final String email, password;
  const SignInRequest({required this.email, required this.password});

  Map<String, dynamic> toJson() => {'email': email.trim(), 'password': password};
}

/// Body of `POST /auth/register`.
class RegisterRequest {
  final String fullName, email, password, confirmPassword;
  final bool acceptedTerms;
  const RegisterRequest({
    required this.fullName,
    required this.email,
    required this.password,
    required this.confirmPassword,
    required this.acceptedTerms,
  });

  Map<String, dynamic> toJson() => {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'password': password,
        'confirm_password': confirmPassword,
        'terms': acceptedTerms,
      };
}

/// Body of `POST /auth/delete`. [reason] and [details] are the optional exit survey.
class DeleteAccountRequest {
  final String password;
  final String? reason, details;
  const DeleteAccountRequest({required this.password, this.reason, this.details});

  Map<String, dynamic> toJson() => {
        'password': password,
        if (reason != null) 'reason': reason,
        if (details != null && details!.trim().isNotEmpty) 'details': details!.trim(),
      };
}

/// Body of `POST /auth/reset`: the token from the emailed link plus the new password.
class ResetPasswordRequest {
  final String token, password;
  const ResetPasswordRequest({required this.token, required this.password});

  Map<String, dynamic> toJson() => {'token': token, 'password': password};
}
