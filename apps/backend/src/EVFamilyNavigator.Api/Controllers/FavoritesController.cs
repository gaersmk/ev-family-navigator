using EVFamilyNavigator.Application.DTOs;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
[ApiController, Route("v1/favorites"), Authorize(Policy = "User")]
public sealed class FavoritesController : ControllerBase
{
    [HttpGet] public IActionResult List() => Ok(Array.Empty<FavoriteDto>());
    [HttpPost] public IActionResult Create([FromBody] CreateFavoriteDto dto) => Created("", dto);
    [HttpPost("{id:guid}/delete")] public IActionResult Delete(Guid id) => NoContent();
}
