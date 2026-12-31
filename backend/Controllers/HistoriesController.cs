using System.Security.Claims;
using backend.Authorization;
using backend.DTOs.History;
using backend.Models;
using backend.Services.History;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace backend.Controllers
{
  [ApiController]
  [Route("api/history")]
  public class HistoriesController : ControllerBase
  {
    private readonly HistoryService _historyService;

    public HistoriesController(HistoryService historyService)
    {
      _historyService = historyService;
    }

    [HttpGet]
    [Authorize(Policy = HistoryPolicies.Read)]
    public async Task<ActionResult<IReadOnlyList<HistoryResponseDto>>> GetHistory(
      [FromQuery] bool includeDeleted,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var histories = await _historyService.GetAsync(
        requesterPublicId,
        isAdmin,
        includeDeleted,
        cancellationToken);
      return Ok(histories);
    }

    [HttpGet("{userPublicId:guid}/{placePublicId:guid}")]
    [Authorize(Policy = HistoryPolicies.Read)]
    public async Task<ActionResult<HistoryResponseDto>> GetByKeys(
      [FromRoute] Guid userPublicId,
      [FromRoute] Guid placePublicId,
      [FromQuery] bool includeDeleted,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var history = await _historyService.GetByKeysAsync(
        userPublicId,
        placePublicId,
        requesterPublicId,
        isAdmin,
        includeDeleted,
        cancellationToken);
      if (history is null)
      {
        return HistoryNotFound(userPublicId, placePublicId);
      }

      return Ok(history);
    }

    [HttpGet("{userPublicId:guid}/mapbox/{mapboxId}")]
    [Authorize(Policy = HistoryPolicies.Read)]
    public async Task<ActionResult<HistoryResponseDto>> GetByMapbox(
      [FromRoute] Guid userPublicId,
      [FromRoute] string mapboxId,
      [FromQuery] bool includeDeleted,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var history = await _historyService.GetByMapboxAsync(
        userPublicId,
        mapboxId,
        requesterPublicId,
        isAdmin,
        includeDeleted,
        cancellationToken);
      if (history is null)
      {
        return HistoryNotFoundByMapbox(userPublicId, mapboxId);
      }

      return Ok(history);
    }

    [HttpPost]
    [Authorize(Policy = HistoryPolicies.Create)]
    public async Task<IActionResult> Create(
      [FromBody] CreateHistoryRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _historyService.RecordAsync(
        requesterPublicId,
        isAdmin,
        request,
        cancellationToken);
      var history = result.History;
      if (result.Failure == HistoryFailure.None && history is not null)
      {
        if (result.IsNew)
        {
          if (history.MapboxId is not null)
          {
            return CreatedAtAction(
              nameof(GetByMapbox),
              new
              {
                userPublicId = history.UserPublicId,
                mapboxId = history.MapboxId
              },
              history);
          }

          return CreatedAtAction(
            nameof(GetByKeys),
            new
            {
              userPublicId = history.UserPublicId,
              placePublicId = history.PlacePublicId
            },
            history);
        }

        return Ok(history);
      }

      return result.Failure switch
      {
        HistoryFailure.Validation => ValidationError(result.Errors),
        HistoryFailure.Unauthorized => Unauthorized(),
        HistoryFailure.Forbidden => Problem(
          statusCode: StatusCodes.Status403Forbidden,
          title: "History not owned",
          detail: "Members can record views only for their own account."),
        HistoryFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "The selected place or user was removed by another request. Reload it and try again."),
        HistoryFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "History conflict",
          detail: "The history entry was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected history creation result.")
      };
    }

    [HttpPut("{userPublicId:guid}/{placePublicId:guid}")]
    [Authorize(Policy = HistoryPolicies.Update)]
    public async Task<IActionResult> Update(
      [FromRoute] Guid userPublicId,
      [FromRoute] Guid placePublicId,
      [FromBody] UpdateHistoryRequestDto request,
      CancellationToken cancellationToken)
    {
      var result = await _historyService.UpdateAsync(
        userPublicId,
        placePublicId,
        request,
        cancellationToken);
      var history = result.History;
      if (result.Failure == HistoryFailure.None && history is not null)
      {
        return Ok(history);
      }

      return result.Failure switch
      {
        HistoryFailure.Validation => ValidationError(result.Errors),
        HistoryFailure.NotFound => HistoryNotFound(userPublicId, placePublicId),
        HistoryFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "A referenced record was removed by another request. Reload the history entry and try again."),
        HistoryFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "History conflict",
          detail: "The history entry was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected history update result.")
      };
    }

    [HttpPut("{userPublicId:guid}/mapbox/{mapboxId}")]
    [Authorize(Policy = HistoryPolicies.Update)]
    public async Task<IActionResult> UpdateByMapbox(
      [FromRoute] Guid userPublicId,
      [FromRoute] string mapboxId,
      [FromBody] UpdateHistoryRequestDto request,
      CancellationToken cancellationToken)
    {
      var result = await _historyService.UpdateByMapboxAsync(
        userPublicId,
        mapboxId,
        request,
        cancellationToken);
      var history = result.History;
      if (result.Failure == HistoryFailure.None && history is not null)
      {
        return Ok(history);
      }

      return result.Failure switch
      {
        HistoryFailure.Validation => ValidationError(result.Errors),
        HistoryFailure.NotFound => HistoryNotFoundByMapbox(userPublicId, mapboxId),
        HistoryFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "A referenced record was removed by another request. Reload the history entry and try again."),
        HistoryFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "History conflict",
          detail: "The history entry was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected history update result.")
      };
    }

    [HttpDelete("{userPublicId:guid}/{placePublicId:guid}")]
    [Authorize(Policy = HistoryPolicies.Delete)]
    public async Task<IActionResult> Delete(
      [FromRoute] Guid userPublicId,
      [FromRoute] Guid placePublicId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _historyService.DeleteAsync(
        userPublicId,
        placePublicId,
        requesterPublicId,
        isAdmin,
        cancellationToken);
      return result.Failure switch
      {
        HistoryFailure.None => NoContent(),
        HistoryFailure.NotFound => HistoryNotFound(userPublicId, placePublicId),
        HistoryFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "History conflict",
          detail: "The history entry was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected history deletion result.")
      };
    }

    [HttpDelete("{userPublicId:guid}/mapbox/{mapboxId}")]
    [Authorize(Policy = HistoryPolicies.Delete)]
    public async Task<IActionResult> DeleteByMapbox(
      [FromRoute] Guid userPublicId,
      [FromRoute] string mapboxId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _historyService.DeleteByMapboxAsync(
        userPublicId,
        mapboxId,
        requesterPublicId,
        isAdmin,
        cancellationToken);
      return result.Failure switch
      {
        HistoryFailure.None => NoContent(),
        HistoryFailure.NotFound => HistoryNotFoundByMapbox(userPublicId, mapboxId),
        HistoryFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "History conflict",
          detail: "The history entry was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected history deletion result.")
      };
    }

    [HttpDelete]
    [Authorize(Policy = HistoryPolicies.Clear)]
    public async Task<IActionResult> Clear(CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out _))
      {
        return Unauthorized();
      }

      var result = await _historyService.ClearAsync(
        requesterPublicId,
        cancellationToken);
      return result.Failure switch
      {
        HistoryFailure.None => NoContent(),
        HistoryFailure.Unauthorized => Unauthorized(),
        HistoryFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "History conflict",
          detail: "A history entry was modified by another request. Reload the history and try again."),
        _ => throw new InvalidOperationException("Unexpected history clearing result.")
      };
    }

    private bool TryGetRequester(out Guid requesterPublicId, out bool isAdmin)
    {
      requesterPublicId = Guid.Empty;
      isAdmin = false;

      var subject = User.FindFirstValue("sub");
      if (!Guid.TryParse(subject, out var publicId))
      {
        return false;
      }

      requesterPublicId = publicId;
      isAdmin = User.IsInRole(nameof(UserRole.Admin));
      return true;
    }

    private ObjectResult HistoryNotFound(Guid userPublicId, Guid placePublicId)
    {
      return Problem(
        statusCode: StatusCodes.Status404NotFound,
        title: "History entry not found",
        detail: $"History entry for user '{userPublicId}' and place '{placePublicId}' was not found.");
    }

    private ObjectResult HistoryNotFoundByMapbox(Guid userPublicId, string mapboxId)
    {
      return Problem(
        statusCode: StatusCodes.Status404NotFound,
        title: "History entry not found",
        detail: $"History entry for user '{userPublicId}' and Mapbox location '{mapboxId}' was not found.");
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
