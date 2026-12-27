using backend.DTOs.PlaceSubmissions;

namespace backend.Services.PlaceSubmissions
{
  public class PlaceSubmissionResult
  {
    private PlaceSubmissionResult(
      PlaceSubmissionFailure failure,
      PlaceSubmissionResponseDto? submission,
      IReadOnlyDictionary<string, string[]> errors)
    {
      Failure = failure;
      Submission = submission;
      Errors = errors;
    }

    public PlaceSubmissionFailure Failure { get; }
    public PlaceSubmissionResponseDto? Submission { get; }
    public IReadOnlyDictionary<string, string[]> Errors { get; }

    public static PlaceSubmissionResult Success(PlaceSubmissionResponseDto submission)
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.None,
        submission,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult Success()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.None,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult Validation(IReadOnlyDictionary<string, string[]> errors)
    {
      return new PlaceSubmissionResult(PlaceSubmissionFailure.Validation, null, errors);
    }

    public static PlaceSubmissionResult Unauthorized()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.Unauthorized,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult Forbidden()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.Forbidden,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult NotFound()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.NotFound,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult NotPending()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.NotPending,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult NotReversible()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.NotReversible,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult TargetPlaceUnavailable()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.TargetPlaceUnavailable,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult CategoryInactive()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.CategoryInactive,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult PendingSubmissionExists()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.PendingSubmissionExists,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult ReferenceConflict()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.ReferenceConflict,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult ConcurrencyConflict()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.ConcurrencyConflict,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceSubmissionResult StorageUnavailable()
    {
      return new PlaceSubmissionResult(
        PlaceSubmissionFailure.StorageUnavailable,
        null,
        new Dictionary<string, string[]>());
    }
  }
}
