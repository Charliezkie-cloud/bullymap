namespace backend.Services.UserFavorites
{
  public enum UserFavoriteFailure
  {
    None,
    Validation,
    Unauthorized,
    Forbidden,
    NotFound,
    ReferenceConflict,
    ConcurrencyConflict
  }
}
