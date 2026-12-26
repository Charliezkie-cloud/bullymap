namespace backend.Services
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
