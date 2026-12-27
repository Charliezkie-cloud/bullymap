namespace backend.Services.PlaceSubmissions
{
  public enum PlaceSubmissionFailure
  {
    None,
    Validation,
    Unauthorized,
    Forbidden,
    NotFound,
    NotPending,
    NotReversible,
    TargetPlaceUnavailable,
    CategoryInactive,
    PendingSubmissionExists,
    ReferenceConflict,
    ConcurrencyConflict,
    StorageUnavailable
  }
}
