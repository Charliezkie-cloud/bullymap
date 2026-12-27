using backend.DTOs.Auth;

namespace backend.Services.Auth
{
  public class AuthResult
  {
    private AuthResult(
      AuthFailure failure,
      AuthResponseDto? response,
      IReadOnlyDictionary<string, string[]> errors)
    {
      Failure = failure;
      Response = response;
      Errors = errors;
    }

    public AuthFailure Failure { get; }
    public AuthResponseDto? Response { get; }
    public IReadOnlyDictionary<string, string[]> Errors { get; }

    public static AuthResult Success(AuthResponseDto response)
    {
      return new AuthResult(AuthFailure.None, response, new Dictionary<string, string[]>());
    }

    public static AuthResult Validation(IReadOnlyDictionary<string, string[]> errors)
    {
      return new AuthResult(AuthFailure.Validation, null, errors);
    }

    public static AuthResult EmailAlreadyRegistered()
    {
      return new AuthResult(
        AuthFailure.EmailAlreadyRegistered,
        null,
        new Dictionary<string, string[]>());
    }

    public static AuthResult InvalidCredentials()
    {
      return new AuthResult(
        AuthFailure.InvalidCredentials,
        null,
        new Dictionary<string, string[]>());
    }
  }
}
