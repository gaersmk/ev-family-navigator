using EVFamilyNavigator.Application.DTOs;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace EVFamilyNavigator.Api.Controllers;
[ApiController, Route("v1/reviews"), Authorize(Policy = "User")]
public sealed class ReviewsController : ControllerBase
{
    [HttpGet] public IActionResult List([FromQuery] string targetKind, [FromQuery] Guid targetId) => Ok(Array.Empty<ReviewDto>());
    [HttpPost] public IActionResult Create([FromBody] CreateReviewDto dto) => Created("", dto);
    [HttpPost("{id:guid}/helpful")] public IActionResult Helpful(Guid id) => Ok(new { id });
}
