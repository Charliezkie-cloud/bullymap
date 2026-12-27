using backend.DTOs.UserFavorites;

namespace backend.Services.UserFavorites
{
  public class UserFavoriteResult
  {
    private UserFavoriteResult(
      UserFavoriteFailure failure,
      UserFavoriteResponseDto? favorite,
      bool isNew,
      IReadOnlyDictionary<string, string[]> errors)
    {
      Failure = failure;
      Favorite = favorite;
      IsNew = isNew;
      Errors = errors;
    }

    public UserFavoriteFailure Failure { get; }
    public UserFavoriteResponseDto? Favorite { get; }
    public bool IsNew { get; }
    public IReadOnlyDictionary<string, string[]> Errors { get; }

    public static UserFavoriteResult Success(
      UserFavoriteResponseDto favorite,
      bool isNew = false)
    {
      return new UserFavoriteResult(
        UserFavoriteFailure.None,
        favorite,
        isNew,
        new Dictionary<string, string[]>());
    }

    public static UserFavoriteResult Success()
    {
      return new UserFavoriteResult(
        UserFavoriteFailure.None,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static UserFavoriteResult Validation(IReadOnlyDictionary<string, string[]> errors)
    {
      return new UserFavoriteResult(
        UserFavoriteFailure.Validation,
        null,
        false,
        errors);
    }

    public static UserFavoriteResult Unauthorized()
    {
      return new UserFavoriteResult(
        UserFavoriteFailure.Unauthorized,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static UserFavoriteResult Forbidden()
    {
      return new UserFavoriteResult(
        UserFavoriteFailure.Forbidden,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static UserFavoriteResult NotFound()
    {
      return new UserFavoriteResult(
        UserFavoriteFailure.NotFound,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static UserFavoriteResult ReferenceConflict()
    {
      return new UserFavoriteResult(
        UserFavoriteFailure.ReferenceConflict,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static UserFavoriteResult ConcurrencyConflict()
    {
      return new UserFavoriteResult(
        UserFavoriteFailure.ConcurrencyConflict,
        null,
        false,
        new Dictionary<string, string[]>());
    }
  }
}
