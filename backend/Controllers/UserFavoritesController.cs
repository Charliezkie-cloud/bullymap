using System.Security.Claims;
using backend.Authorization;
using backend.DTOs.UserFavorites;
using backend.Models;
using backend.Services.UserFavorites;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace backend.Controllers
{
  [ApiController]
  [Route("api/favorites")]
  public class UserFavoritesController : ControllerBase
  {
    private readonly UserFavoriteService _userFavoriteService;

    public UserFavoritesController(UserFavoriteService userFavoriteService)
    {
      _userFavoriteService = userFavoriteService;
    }

    [HttpGet]
    [Authorize(Policy = UserFavoritePolicies.Read)]
    public async Task<ActionResult<IReadOnlyList<UserFavoriteResponseDto>>> GetFavorites(
      [FromQuery] bool includeDeleted,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var favorites = await _userFavoriteService.GetAsync(
        requesterPublicId,
        isAdmin,
        includeDeleted,
        cancellationToken);
      return Ok(favorites);
    }

    [HttpGet("{userPublicId:guid}/{placePublicId:guid}")]
    [Authorize(Policy = UserFavoritePolicies.Read)]
    public async Task<ActionResult<UserFavoriteResponseDto>> GetByKeys(
      [FromRoute] Guid userPublicId,
      [FromRoute] Guid placePublicId,
      [FromQuery] bool includeDeleted,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var favorite = await _userFavoriteService.GetByKeysAsync(
        userPublicId,
        placePublicId,
        requesterPublicId,
        isAdmin,
        includeDeleted,
        cancellationToken);
      if (favorite is null)
      {
        return FavoriteNotFound(userPublicId, placePublicId);
      }

      return Ok(favorite);
    }

    [HttpGet("{userPublicId:guid}/mapbox/{mapboxId}")]
    [Authorize(Policy = UserFavoritePolicies.Read)]
    public async Task<ActionResult<UserFavoriteResponseDto>> GetByMapbox(
      [FromRoute] Guid userPublicId,
      [FromRoute] string mapboxId,
      [FromQuery] bool includeDeleted,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var favorite = await _userFavoriteService.GetByMapboxAsync(
        userPublicId,
        mapboxId,
        requesterPublicId,
        isAdmin,
        includeDeleted,
        cancellationToken);
      if (favorite is null)
      {
        return FavoriteNotFoundByMapbox(userPublicId, mapboxId);
      }

      return Ok(favorite);
    }

    [HttpPost]
    [Authorize(Policy = UserFavoritePolicies.Create)]
    public async Task<IActionResult> Create(
      [FromBody] CreateUserFavoriteRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _userFavoriteService.CreateAsync(
        requesterPublicId,
        isAdmin,
        request,
        cancellationToken);
      var favorite = result.Favorite;
      if (result.Failure == UserFavoriteFailure.None && favorite is not null)
      {
        if (result.IsNew)
        {
          if (favorite.MapboxId is not null)
          {
            return CreatedAtAction(
              nameof(GetByMapbox),
              new
              {
                userPublicId = favorite.UserPublicId,
                mapboxId = favorite.MapboxId
              },
              favorite);
          }

          return CreatedAtAction(
            nameof(GetByKeys),
            new
            {
              userPublicId = favorite.UserPublicId,
              placePublicId = favorite.PlacePublicId
            },
            favorite);
        }

        return Ok(favorite);
      }

      return result.Failure switch
      {
        UserFavoriteFailure.Validation => ValidationError(result.Errors),
        UserFavoriteFailure.Unauthorized => Unauthorized(),
        UserFavoriteFailure.Forbidden => Problem(
          statusCode: StatusCodes.Status403Forbidden,
          title: "Favorite not owned",
          detail: "Members can favorite places only for their own account."),
        UserFavoriteFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "The selected place or user was removed by another request. Reload it and try again."),
        UserFavoriteFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Favorite conflict",
          detail: "The favorite was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected favorite creation result.")
      };
    }

    [HttpPut("{userPublicId:guid}/{placePublicId:guid}")]
    [Authorize(Policy = UserFavoritePolicies.Update)]
    public async Task<IActionResult> Update(
      [FromRoute] Guid userPublicId,
      [FromRoute] Guid placePublicId,
      [FromBody] UpdateUserFavoriteRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _userFavoriteService.UpdateAsync(
        userPublicId,
        placePublicId,
        requesterPublicId,
        isAdmin,
        request,
        cancellationToken);
      var favorite = result.Favorite;
      if (result.Failure == UserFavoriteFailure.None && favorite is not null)
      {
        return Ok(favorite);
      }

      return result.Failure switch
      {
        UserFavoriteFailure.Validation => ValidationError(result.Errors),
        UserFavoriteFailure.NotFound => FavoriteNotFound(userPublicId, placePublicId),
        UserFavoriteFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Favorite conflict",
          detail: "The favorite was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected favorite update result.")
      };
    }

    [HttpPut("{userPublicId:guid}/mapbox/{mapboxId}")]
    [Authorize(Policy = UserFavoritePolicies.Update)]
    public async Task<IActionResult> UpdateByMapbox(
      [FromRoute] Guid userPublicId,
      [FromRoute] string mapboxId,
      [FromBody] UpdateUserFavoriteRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _userFavoriteService.UpdateByMapboxAsync(
        userPublicId,
        mapboxId,
        requesterPublicId,
        isAdmin,
        request,
        cancellationToken);
      var favorite = result.Favorite;
      if (result.Failure == UserFavoriteFailure.None && favorite is not null)
      {
        return Ok(favorite);
      }

      return result.Failure switch
      {
        UserFavoriteFailure.Validation => ValidationError(result.Errors),
        UserFavoriteFailure.NotFound => FavoriteNotFoundByMapbox(userPublicId, mapboxId),
        UserFavoriteFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Favorite conflict",
          detail: "The favorite was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected favorite update result.")
      };
    }

    [HttpDelete("{userPublicId:guid}/{placePublicId:guid}")]
    [Authorize(Policy = UserFavoritePolicies.Delete)]
    public async Task<IActionResult> Delete(
      [FromRoute] Guid userPublicId,
      [FromRoute] Guid placePublicId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _userFavoriteService.DeleteAsync(
        userPublicId,
        placePublicId,
        requesterPublicId,
        isAdmin,
        cancellationToken);
      return result.Failure switch
      {
        UserFavoriteFailure.None => NoContent(),
        UserFavoriteFailure.NotFound => FavoriteNotFound(userPublicId, placePublicId),
        UserFavoriteFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Favorite conflict",
          detail: "The favorite was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected favorite deletion result.")
      };
    }

    [HttpDelete("{userPublicId:guid}/mapbox/{mapboxId}")]
    [Authorize(Policy = UserFavoritePolicies.Delete)]
    public async Task<IActionResult> DeleteByMapbox(
      [FromRoute] Guid userPublicId,
      [FromRoute] string mapboxId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _userFavoriteService.DeleteByMapboxAsync(
        userPublicId,
        mapboxId,
        requesterPublicId,
        isAdmin,
        cancellationToken);
      return result.Failure switch
      {
        UserFavoriteFailure.None => NoContent(),
        UserFavoriteFailure.NotFound => FavoriteNotFoundByMapbox(userPublicId, mapboxId),
        UserFavoriteFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Favorite conflict",
          detail: "The favorite was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected favorite deletion result.")
      };
    }

    [HttpDelete]
    [Authorize(Policy = UserFavoritePolicies.Clear)]
    public async Task<IActionResult> Clear(CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out _))
      {
        return Unauthorized();
      }

      var result = await _userFavoriteService.ClearAsync(
        requesterPublicId,
        cancellationToken);
      return result.Failure switch
      {
        UserFavoriteFailure.None => NoContent(),
        UserFavoriteFailure.Unauthorized => Unauthorized(),
        UserFavoriteFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Favorite conflict",
          detail: "A favorite was modified by another request. Reload the favorites and try again."),
        _ => throw new InvalidOperationException("Unexpected favorite clearing result.")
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

    private ObjectResult FavoriteNotFound(Guid userPublicId, Guid placePublicId)
    {
      return Problem(
        statusCode: StatusCodes.Status404NotFound,
        title: "Favorite not found",
        detail: $"Favorite for user '{userPublicId}' and place '{placePublicId}' was not found.");
    }

    private ObjectResult FavoriteNotFoundByMapbox(Guid userPublicId, string mapboxId)
    {
      return Problem(
        statusCode: StatusCodes.Status404NotFound,
        title: "Favorite not found",
        detail: $"Favorite for user '{userPublicId}' and Mapbox location '{mapboxId}' was not found.");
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
