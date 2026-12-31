namespace backend.Services.Histories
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
