using backend.DTOs.Profiles;

namespace backend.Services.Profiles
{
  public class ProfileResult
  {
    private ProfileResult(
      ProfileFailure failure,
      ProfileResponseDto? profile,
      IReadOnlyDictionary<string, string[]> errors)
    {
      Failure = failure;
      Profile = profile;
      Errors = errors;
    }

    public ProfileFailure Failure { get; }
    public ProfileResponseDto? Profile { get; }
    public IReadOnlyDictionary<string, string[]> Errors { get; }

    public static ProfileResult Success(ProfileResponseDto profile)
    {
      return new ProfileResult(
        ProfileFailure.None,
        profile,
        new Dictionary<string, string[]>());
    }

    public static ProfileResult Success()
    {
      return new ProfileResult(
        ProfileFailure.None,
        null,
        new Dictionary<string, string[]>());
    }

    public static ProfileResult Validation(IReadOnlyDictionary<string, string[]> errors)
    {
      return new ProfileResult(ProfileFailure.Validation, null, errors);
    }

    public static ProfileResult Unauthorized()
    {
      return new ProfileResult(
        ProfileFailure.Unauthorized,
        null,
        new Dictionary<string, string[]>());
    }

    public static ProfileResult NotFound()
    {
      return new ProfileResult(
        ProfileFailure.NotFound,
        null,
        new Dictionary<string, string[]>());
    }

    public static ProfileResult EmailAlreadyRegistered()
    {
      return new ProfileResult(
        ProfileFailure.EmailAlreadyRegistered,
        null,
        new Dictionary<string, string[]>());
    }

    public static ProfileResult ConcurrencyConflict()
    {
      return new ProfileResult(
        ProfileFailure.ConcurrencyConflict,
        null,
        new Dictionary<string, string[]>());
    }
  }
}
