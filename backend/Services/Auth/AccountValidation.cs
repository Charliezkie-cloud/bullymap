using System.Text;
using System.Text.RegularExpressions;

namespace backend.Services.Auth
{
  public static class AccountValidation
  {
    private const int NameMaxLength = 100;
    private const int EmailMaxLength = 254;
    private const int EmailLocalPartMaxLength = 64;
    private const int EmailDomainMaxLength = 253;
    private const int PasswordMinLength = 8;
    private const int PasswordMaxLength = 128;
    private const int LocationMaxLength = 255;

    private static readonly DateOnly MinimumBirthDate = new(1900, 1, 1);
    private static readonly string[] SuffixOptions = ["Jr.", "Sr.", "II", "III", "IV", "V"];

    private static readonly Regex NamePattern = new(
      @"\A[\p{L}\p{M} '.\-]+\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex NameLetterPattern = new(
      @"\p{L}",
      RegexOptions.CultureInvariant);

    private static readonly Regex EmailPattern = new(
      @"\A[A-Za-z0-9_%+\-]+(?:\.[A-Za-z0-9_%+\-]+)*@(?:[A-Za-z0-9](?:[A-Za-z0-9\-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,63}\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex PhonePattern = new(
      @"\A\+[1-9][0-9]{1,14}\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex LocationPattern = new(
      @"\A[\p{L}\p{M}\p{Nd} .,'/#-]+\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex LocationValuePattern = new(
      @"[\p{L}\p{Nd}]",
      RegexOptions.CultureInvariant);

    public static string NormalizeEmail(
      string? value,
      IDictionary<string, string[]> errors)
    {
      var email = value?.Trim();
      if (string.IsNullOrEmpty(email))
      {
        SetError(errors, "email", "Email is required.");
        return string.Empty;
      }

      email = email.ToLowerInvariant();
      if (email.Length > EmailMaxLength)
      {
        SetError(errors, "email", "Email is too long.");
        return email;
      }

      if (!EmailPattern.IsMatch(email))
      {
        SetError(errors, "email", "Enter a valid email address.");
        return email;
      }

      var separatorIndex = email.LastIndexOf('@');
      var localPartLength = separatorIndex;
      var domainLength = email.Length - separatorIndex - 1;
      if (localPartLength > EmailLocalPartMaxLength || domainLength > EmailDomainMaxLength)
      {
        SetError(errors, "email", "Enter a valid email address.");
      }

      return email;
    }

    public static string ValidatePassword(
      string? password,
      string field,
      IDictionary<string, string[]> errors)
    {
      if (string.IsNullOrEmpty(password))
      {
        SetError(errors, field, "Password is required.");
        return string.Empty;
      }

      if (string.IsNullOrWhiteSpace(password))
      {
        SetError(errors, field, "Password cannot contain only whitespace.");
        return password;
      }

      if (password.Length < PasswordMinLength)
      {
        SetError(errors, field, $"Password must be at least {PasswordMinLength} characters.");
        return password;
      }

      if (password.Length > PasswordMaxLength)
      {
        SetError(errors, field, $"Password must be at most {PasswordMaxLength} characters.");
      }

      return password;
    }

    public static void ValidatePasswordConfirmation(
      string? password,
      string? confirmation,
      IDictionary<string, string[]> errors)
    {
      if (string.IsNullOrEmpty(confirmation))
      {
        SetError(errors, "confirmPassword", "Password confirmation is required.");
        return;
      }

      if (!string.Equals(password, confirmation, StringComparison.Ordinal))
      {
        SetError(errors, "confirmPassword", "Passwords do not match.");
      }
    }

    public static string? NormalizeName(
      string? value,
      string field,
      string label,
      bool isRequired,
      IDictionary<string, string[]> errors)
    {
      var name = value?.Trim();
      if (string.IsNullOrEmpty(name))
      {
        if (isRequired)
        {
          SetError(errors, field, $"{label} is required.");
        }

        return null;
      }

      name = name.Normalize(NormalizationForm.FormC);
      if (name.Length > NameMaxLength)
      {
        SetError(errors, field, $"{label} must be at most {NameMaxLength} characters.");
        return name;
      }

      if (!NamePattern.IsMatch(name) || !NameLetterPattern.IsMatch(name))
      {
        SetError(
          errors,
          field,
          $"{label} can contain only letters, spaces, apostrophes, hyphens, and periods.");
      }

      return name;
    }

    public static string? NormalizeSuffix(
      string? value,
      IDictionary<string, string[]> errors)
    {
      var suffix = value?.Trim();
      if (string.IsNullOrEmpty(suffix))
      {
        return null;
      }

      var standardSuffix = SuffixOptions.FirstOrDefault(
        option => string.Equals(option, suffix, StringComparison.OrdinalIgnoreCase));
      if (standardSuffix is null)
      {
        SetError(errors, "suffix", "Suffix must be Jr., Sr., II, III, IV, or V.");
        return null;
      }

      return standardSuffix;
    }

    public static string? NormalizePhone(
      string? value,
      IDictionary<string, string[]> errors)
    {
      var phone = value?.Trim();
      if (string.IsNullOrEmpty(phone))
      {
        return null;
      }

      if (!PhonePattern.IsMatch(phone))
      {
        SetError(errors, "phone", "Phone must be a valid E.164 number.");
      }

      return phone;
    }

    public static string? NormalizeLocation(
      string? value,
      IDictionary<string, string[]> errors)
    {
      var location = value?.Trim();
      if (string.IsNullOrEmpty(location))
      {
        return null;
      }

      location = location.Normalize(NormalizationForm.FormC);
      if (location.Length > LocationMaxLength)
      {
        SetError(errors, "location", $"Location must be at most {LocationMaxLength} characters.");
        return location;
      }

      if (!LocationPattern.IsMatch(location) || !LocationValuePattern.IsMatch(location))
      {
        SetError(
          errors,
          "location",
          "Location can contain only letters, numbers, spaces, commas, periods, apostrophes, hyphens, slashes, and #.");
      }

      return location;
    }

    public static void ValidateBirthDate(
      DateOnly? birthDate,
      IDictionary<string, string[]> errors)
    {
      if (birthDate is null)
      {
        return;
      }

      var today = DateOnly.FromDateTime(DateTime.UtcNow);
      if (birthDate < MinimumBirthDate || birthDate > today)
      {
        SetError(errors, "birthDate", "Birth date must be between 1900-01-01 and today.");
      }
    }

    private static void SetError(
      IDictionary<string, string[]> errors,
      string field,
      string message)
    {
      errors[field] = [message];
    }
  }
}
