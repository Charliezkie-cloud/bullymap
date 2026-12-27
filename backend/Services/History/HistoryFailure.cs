namespace backend.Services.History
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
