namespace backend.Services
{
  public enum PlaceSubmissionFailure
  {
    None,
    Validation,
    Unauthorized,
    Forbidden,
    NotFound,
    NotPending,
    PendingSubmissionExists,
    ReferenceConflict,
    ConcurrencyConflict
  }
}
