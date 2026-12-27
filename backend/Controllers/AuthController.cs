using backend.DTOs.Auth;
using backend.Services.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;
using Microsoft.AspNetCore.RateLimiting;

namespace backend.Controllers
{
  [ApiController]
  [Route("api/[controller]")]
  [EnableRateLimiting("auth")]
  public class AuthController : ControllerBase
  {
    private readonly AuthService _authService;

    public AuthController(AuthService authService)
    {
      _authService = authService;
    }

    [HttpPost("register")]
    [AllowAnonymous]
    public async Task<IActionResult> Register(
      [FromBody] RegisterRequestDto request,
      CancellationToken cancellationToken)
    {
      var result = await _authService.RegisterAsync(request, cancellationToken);
      return result.Failure switch
      {
        AuthFailure.None => StatusCode(StatusCodes.Status201Created, result.Response),
        AuthFailure.Validation => ValidationError(result.Errors),
        AuthFailure.EmailAlreadyRegistered => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Email already registered",
          detail: "An account with this email already exists."),
        _ => throw new InvalidOperationException("Unexpected registration result.")
      };
    }

    [HttpPost("login")]
    [AllowAnonymous]
    public async Task<IActionResult> Login(
      [FromBody] LoginRequestDto request,
      CancellationToken cancellationToken)
    {
      var result = await _authService.LoginAsync(request, cancellationToken);
      return result.Failure switch
      {
        AuthFailure.None => Ok(result.Response),
        AuthFailure.Validation => ValidationError(result.Errors),
        AuthFailure.InvalidCredentials => Problem(
          statusCode: StatusCodes.Status401Unauthorized,
          title: "Invalid credentials",
          detail: "Invalid email or password."),
        _ => throw new InvalidOperationException("Unexpected login result.")
      };
    }

    private IActionResult ValidationError(IReadOnlyDictionary<string, string[]> errors)
    {
      var modelState = new ModelStateDictionary();
      foreach (var fieldErrors in errors)
      {
        foreach (var message in fieldErrors.Value)
        {
          modelState.AddModelError(fieldErrors.Key, message);
        }
      }

      return ValidationProblem(modelState);
    }
  }
}
