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
    NotReversible,
    TargetPlaceUnavailable,
    CategoryInactive,
    PendingSubmissionExists,
    ReferenceConflict,
    ConcurrencyConflict,
    StorageUnavailable
  }
}
