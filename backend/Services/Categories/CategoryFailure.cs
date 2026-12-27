namespace backend.Services.Categories
{
  public enum CategoryFailure
  {
    None,
    Validation,
    NotFound,
    CodeAlreadyExists,
    InUse,
    ConcurrencyConflict
  }
}
