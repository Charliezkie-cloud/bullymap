namespace backend.Services
{
  public enum HistoryFailure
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
