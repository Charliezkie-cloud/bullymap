using backend.DTOs.Favorites;

namespace backend.Services.Favorites
{
  public class FavoriteResult
  {
    private FavoriteResult(
      FavoriteFailure failure,
      FavoriteResponseDto? favorite,
      bool isNew,
      IReadOnlyDictionary<string, string[]> errors)
    {
      Failure = failure;
      Favorite = favorite;
      IsNew = isNew;
      Errors = errors;
    }

    public FavoriteFailure Failure { get; }
    public FavoriteResponseDto? Favorite { get; }
    public bool IsNew { get; }
    public IReadOnlyDictionary<string, string[]> Errors { get; }

    public static FavoriteResult Success(
      FavoriteResponseDto favorite,
      bool isNew = false)
    {
      return new FavoriteResult(
        FavoriteFailure.None,
        favorite,
        isNew,
        new Dictionary<string, string[]>());
    }

    public static FavoriteResult Success()
    {
      return new FavoriteResult(
        FavoriteFailure.None,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static FavoriteResult Validation(IReadOnlyDictionary<string, string[]> errors)
    {
      return new FavoriteResult(
        FavoriteFailure.Validation,
        null,
        false,
        errors);
    }

    public static FavoriteResult Unauthorized()
    {
      return new FavoriteResult(
        FavoriteFailure.Unauthorized,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static FavoriteResult Forbidden()
    {
      return new FavoriteResult(
        FavoriteFailure.Forbidden,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static FavoriteResult NotFound()
    {
      return new FavoriteResult(
        FavoriteFailure.NotFound,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static FavoriteResult ReferenceConflict()
    {
      return new FavoriteResult(
        FavoriteFailure.ReferenceConflict,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static FavoriteResult ConcurrencyConflict()
    {
      return new FavoriteResult(
        FavoriteFailure.ConcurrencyConflict,
        null,
        false,
        new Dictionary<string, string[]>());
    }
  }
}
