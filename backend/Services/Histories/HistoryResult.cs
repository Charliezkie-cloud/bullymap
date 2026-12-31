using backend.DTOs.Histories;

namespace backend.Services.Histories
{
  public class HistoryResult
  {
    private HistoryResult(
      HistoryFailure failure,
      HistoryResponseDto? history,
      bool isNew,
      IReadOnlyDictionary<string, string[]> errors)
    {
      Failure = failure;
      History = history;
      IsNew = isNew;
      Errors = errors;
    }

    public HistoryFailure Failure { get; }
    public HistoryResponseDto? History { get; }
    public bool IsNew { get; }
    public IReadOnlyDictionary<string, string[]> Errors { get; }

    public static HistoryResult Success(HistoryResponseDto history, bool isNew = false)
    {
      return new HistoryResult(
        HistoryFailure.None,
        history,
        isNew,
        new Dictionary<string, string[]>());
    }

    public static HistoryResult Success()
    {
      return new HistoryResult(
        HistoryFailure.None,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static HistoryResult Validation(IReadOnlyDictionary<string, string[]> errors)
    {
      return new HistoryResult(
        HistoryFailure.Validation,
        null,
        false,
        errors);
    }

    public static HistoryResult Unauthorized()
    {
      return new HistoryResult(
        HistoryFailure.Unauthorized,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static HistoryResult Forbidden()
    {
      return new HistoryResult(
        HistoryFailure.Forbidden,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static HistoryResult NotFound()
    {
      return new HistoryResult(
        HistoryFailure.NotFound,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static HistoryResult ReferenceConflict()
    {
      return new HistoryResult(
        HistoryFailure.ReferenceConflict,
        null,
        false,
        new Dictionary<string, string[]>());
    }

    public static HistoryResult ConcurrencyConflict()
    {
      return new HistoryResult(
        HistoryFailure.ConcurrencyConflict,
        null,
        false,
        new Dictionary<string, string[]>());
    }
  }
}
