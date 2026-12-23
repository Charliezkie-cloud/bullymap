namespace backend.Services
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
